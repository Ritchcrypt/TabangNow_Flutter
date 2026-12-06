import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class DistressSignalPage {
  const DistressSignalPage({required this.alerts, required this.currentPage,
    required this.lastPage, required this.total});

  final List<Map<String, dynamic>> alerts;
  final int currentPage;
  final int lastPage;
  final int total;
}

String distressDisplayCode(Map<String, dynamic> alert) {
  final id = int.tryParse(alert['id']?.toString() ?? '');
  if (id != null && id > 0) {
    return 'SOS-$id';
  }
  return alert['alert_code']?.toString() ?? 'SOS';
}

String distressReportedTime(Map<String, dynamic> alert) {
  final raw = alert.containsKey('reported_at')
      ? alert['reported_at'] : alert['triggered_at'];
  final time = DateTime.tryParse(raw?.toString() ?? '');
  if (time == null) {
    return 'Unknown';
  }
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}

class DistressSignalService {
  DistressSignalService({required this.authService, http.Client? client})
    : _client = client ?? http.Client();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  final AuthService authService;
  final http.Client _client;

  Future<DistressSignalPage> index({
    int page = 1,
    String query = '',
    String status = '',
    String? searchField,
    bool residentView = false,
  }) async {
    final path = residentView ? 'emergency-alerts/mine' : 'emergency-alerts';
    final uri = Uri.parse('$baseUrl/api/v1/$path').replace(
      queryParameters: <String, String>{
        'page': '$page',
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (searchField != null && query.trim().isNotEmpty) 'search_field': searchField,
        if (status.isNotEmpty) 'status': status,
      },
    );
    final response = await _client.get(uri, headers: await _headers());
    final payload = await _decodeAuthorized(response);
    final rawData = payload['data'];
    final alerts = rawData is List
        ? rawData.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
        : <Map<String, dynamic>>[];
    final rawMeta = payload['meta'];
    final meta = rawMeta is Map ? Map<String, dynamic>.from(rawMeta) : <String, dynamic>{};
    int number(String key, int fallback) => int.tryParse(meta[key]?.toString() ?? '') ?? fallback;
    return DistressSignalPage(alerts: alerts, currentPage: number('current_page', 1),
      lastPage: number('last_page', 1), total: number('total', alerts.length));
  }

  Future<Map<String, dynamic>> show(int alertId, {bool residentView = false}) async {
    final path = residentView ? 'emergency-alerts/mine' : 'emergency-alerts';
    final response = await _client.get(
      Uri.parse('$baseUrl/api/v1/$path/$alertId'),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 8));

    final payload = await _decodeAuthorized(response);
    final rawData = payload['data'];

    return rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : <String, dynamic>{};
  }

  Future<Uint8List?> reporterPhoto(int alertId) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/v1/emergency-alerts/$alertId/reporter-photo'),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 8));
    if (response.statusCode == 401) {
      await authService.clearToken();
    }
    final type = response.headers['content-type']?.split(';').first.trim().toLowerCase();
    if (response.statusCode != 200 ||
        !const {'image/jpeg', 'image/png', 'image/webp'}.contains(type)) {
      return null;
    }
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> liveLocation(int alertId, String token) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/v1/emergency-alerts/$alertId/live-location'),
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 8));
    return _decodeLive(response);
  }

  Future<Map<String, dynamic>> updateLiveLocation(int alertId, String token,
      {required bool residentView, required Map<String, dynamic> data}) async {
    final suffix = residentView ? '/reporter' : '';
    final response = await _client.post(
      Uri.parse('$baseUrl/api/v1/emergency-alerts/$alertId/live-location$suffix'),
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token',
        'Content-Type': 'application/json'}, body: jsonEncode(data),
    ).timeout(const Duration(seconds: 8));
    return _decodeLive(response);
  }

  Map<String, dynamic> _decodeLive(http.Response response) {
    final data = _decodeJson(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    throw AuthException(_message(data), statusCode: response.statusCode);
  }

  Future<Map<String, String>> emergencyTypes() async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/v1/emergency/types'), headers: await _headers());
    return _typeOptions(await _decodeAuthorized(response));
  }

  Future<Map<String, String>> manageEmergencyType({required String action,
      required String value}) async {
    final headers = await _headers();
    headers['Content-Type'] = 'application/json';
    final response = await _client.post(
      Uri.parse('$baseUrl/api/v1/emergency/types/manage'), headers: headers,
      body: jsonEncode({'type_action': action,
        (action == 'add' ? 'type_label' : 'type_key'): value}));
    return _typeOptions(await _decodeAuthorized(response));
  }

  Map<String, String> _typeOptions(Map<String, dynamic> payload) {
    final raw = payload['data'];
    if (raw is! Map) {
      throw const AuthException('Emergency type directory unavailable.');
    }
    return raw.map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<Map<String, dynamic>> acknowledge(int alertId) async {
    return _stateChange(alertId, 'acknowledge');
  }

  Future<Map<String, dynamic>> resolve(int alertId) async {
    return _stateChange(alertId, 'resolve');
  }

  Future<void> delete(int alertId) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl/api/v1/emergency-alerts/$alertId'),
      headers: await _headers(),
    );

    await _decodeAuthorized(response);
  }

  Future<int> deleteAll() async {
    final response = await _client.delete(
      Uri.parse('$baseUrl/api/v1/emergency-alerts'),
      headers: await _headers(),
    );

    final payload = await _decodeAuthorized(response);
    final rawData = payload['data'];

    if (rawData is! Map) {
      return 0;
    }

    final data = Map<String, dynamic>.from(rawData);
    return int.tryParse(data['deleted_count']?.toString() ?? '') ?? 0;
  }

  Future<Map<String, dynamic>> _stateChange(int alertId, String action) async {
    final response = await _client.patch(
      Uri.parse('$baseUrl/api/v1/emergency-alerts/$alertId/$action'),
      headers: await _headers(),
    );

    final payload = await _decodeAuthorized(response);
    final rawData = payload['data'];

    return rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : <String, dynamic>{};
  }

  Future<Map<String, String>> _headers() async {
    final token = await authService.getToken();

    if (token == null || token.isEmpty) {
      throw const AuthException(
        'No authenticated session was found.',
        statusCode: 401,
      );
    }

    return <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> _decodeAuthorized(http.Response response) async {
    final data = _decodeJson(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      if (response.statusCode == 401) {
        await authService.clearToken();
      }
    }

    throw AuthException(_message(data), statusCode: response.statusCode);
  }

  Map<String, dynamic> _decodeJson(String body) {
    if (body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    final decoded = jsonDecode(body);

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }

    return <String, dynamic>{};
  }

  String _message(Map<String, dynamic> data) {
    final message = data['message']?.toString().trim();

    return message != null && message.isNotEmpty
        ? message
        : 'The Distress Signal request could not be completed.';
  }
}
