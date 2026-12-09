import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'mobile_sos_service.dart';

class CurrentLocationService {
  const CurrentLocationService(this.authService);
  final AuthService authService;
  static const _baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:8000');

  Future<Position> acquire() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Enable location services and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
      throw StateError('Location permission is required. Check app settings or select manually.');
    }
    bool valid(Position? position) {
      if (position == null) return false;
      final age = DateTime.now().difference(position.timestamp).inMilliseconds;
      return position.latitude.isFinite && position.longitude.isFinite &&
          position.latitude.abs() <= 90 && position.longitude.abs() <= 180 &&
          position.accuracy.isFinite && position.accuracy > 0 &&
          position.accuracy <= 100000 && age >= -5000 && age <= 30000;
    }
    Future<Position?> attempt(LocationAccuracy accuracy, int seconds) async {
      try {
        return await Geolocator.getCurrentPosition(locationSettings: LocationSettings(
          accuracy: accuracy, timeLimit: Duration(seconds: seconds),
        ));
      } catch (_) {
        return null;
      }
    }
    final first = await attempt(LocationAccuracy.high, 12);
    Position? best = valid(first) ? first : null;
    if (best == null || best.accuracy > 75) {
      final second = await attempt(best == null ? LocationAccuracy.medium : LocationAccuracy.best, 6);
      if (second != null && valid(second) && (best == null || !valid(best) || second.accuracy < best.accuracy)) {
        best = second;
      }
    }
    if (best == null || !valid(best)) {
      throw StateError('Current location unavailable. Enable device location or select manually.');
    }
    return best;
  }

  // Reuse the actual SOS acquisition path for announcements, including recent
  // last-known location. Unlike SOS, recipient selection needs confirmation.
  Future<MobileSosLocation> acquireAnnouncementLocation() async {
    final client = http.Client();
    final MobileSosLocation fix;
    try {
      fix = await MobileSosService(authService: authService, client: client).acquireLocation();
    } finally {
      client.close();
    }
    final age = fix.capturedAt == null ? null : DateTime.now().difference(fix.capturedAt!).inMilliseconds;
    final accuracy = fix.accuracyMeters;
    if (age == null || age < -5000 || age > 900000 ||
        !fix.latitude.isFinite || fix.latitude.abs() > 90 ||
        !fix.longitude.isFinite || fix.longitude.abs() > 180 ||
        accuracy == null || !accuracy.isFinite || accuracy <= 0 || accuracy > 100000) {
      throw StateError('Current or recent last-known location unavailable. Retry or select manually.');
    }
    return fix;
  }

  Future<Map<String, dynamic>?> suggestBarangay(Position position) =>
      _suggest(position.latitude, position.longitude, position.accuracy);

  Future<Map<String, dynamic>?> suggestAnnouncementBarangay(MobileSosLocation fix) =>
      _suggest(fix.latitude, fix.longitude, fix.accuracyMeters!, announcement: true);

  Future<Map<String, dynamic>?> _suggest(double latitude, double longitude, double accuracy, {bool announcement = false}) async {
    final token = await authService.getToken();
    if (token == null || token.isEmpty) return null;
    try {
      final response = await http.post(Uri.parse('$_baseUrl/api/v1/current-location/barangay'),
        headers: {'Accept':'application/json','Content-Type':'application/json','Authorization':'Bearer $token'},
        body: jsonEncode({'latitude':latitude,'longitude':longitude,'accuracy':accuracy, if (announcement) 'purpose':'announcement'}),
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body);
      if (data is! Map || data['data'] is! Map) return null;
      return Map<String, dynamic>.from(data['data'] as Map);
    } catch (_) { return null; }
  }
}
