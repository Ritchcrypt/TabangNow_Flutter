import 'dao_boundary_layer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../services/distress_signal_service.dart';

class DistressLiveLocationPanel extends StatefulWidget {
  const DistressLiveLocationPanel({super.key, required this.service,
    required this.alertId, required this.residentView, required this.resolved,
    required this.point});
  final DistressSignalService service;
  final int alertId;
  final bool residentView;
  final bool resolved;
  final LatLng? point;

  @override
  State<DistressLiveLocationPanel> createState() => _DistressLiveLocationPanelState();
}

class _DistressLiveLocationPanelState extends State<DistressLiveLocationPanel>
    with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _expiry;
  String? _token;
  String? _session;
  bool _busy = false;
  bool _foreground = true;
  bool _canShare = false;
  bool _satellite = false;
  bool _ended = false;
  bool _followLive = false;
  String _status = 'Checking live location…';
  List<Map<String, dynamic>> _locations = [];
  final MapController _map = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.resolved) {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) unawaited(_tick()); });
      _timer = Timer.periodic(const Duration(seconds: 5), (_) => unawaited(_tick()));
    }
  }

  bool get _visible => mounted && _foreground && !_ended &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<Map<String, dynamic>> _send(String token, String session, String action,
      [Map<String, dynamic> extra = const {}]) => widget.service.updateLiveLocation(
      widget.alertId, token, residentView: widget.residentView,
      data: {'action': action, 'session': session, ...extra});

  Future<void> _stopRemote(String token, String session) async {
    try { await _send(token, session, 'stop'); } catch (_) { /* Server expiry is the fallback. */ }
  }

  void _stop() {
    final token = _token;
    final session = _session;
    _session = null;
    _expiry?.cancel();
    if (token != null && session != null) unawaited(_stopRemote(token, session));
    if (mounted) setState(() { _locations = []; _status = 'Live sharing stopped.'; });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) return;
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _stop();
    } else {
      unawaited(_tick());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _expiry?.cancel();
    final token = _token;
    final session = _session;
    _session = null;
    if (token != null && session != null) unawaited(_stopRemote(token, session));
    _map.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy || !_visible || !_canShare || _token == null) return;
    final token = _token!;
    setState(() { _busy = true; _status = 'Requesting location permission…'; });
    String? session;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Enable device location services first.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.always && permission != LocationPermission.whileInUse) {
        throw StateError('Location permission is required.');
      }
      if (!_visible || await widget.service.authService.getToken() != token) return;
      session = _uuid();
      _session = session;
      await _send(token, session, 'start');
      if (!_visible || _session != session) { await _stopRemote(token, session); return; }
      setState(() { _status = 'Waiting for current GPS location…'; });
    } catch (error) {
      if (session != null) { _session = null; await _stopRemote(token, session); }
      if (mounted) setState(() { _status = error is StateError ? error.message.toString() : 'Unable to start live location. Check connection and retry.'; });
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
    if (mounted) unawaited(_tick());
  }

  Future<void> _tick() async {
    if (!mounted || widget.resolved || _ended || _busy) return;
    if (!_visible) { if (_session != null || _locations.isNotEmpty) _stop(); return; }
    _busy = true;
    final started = DateTime.now();
    try {
      final token = await widget.service.authService.getToken();
      if (token == null || (_token != null && token != _token)) {
        _stop(); _ended = true; return;
      }
      _token = token;
      final session = _session;
      if (session != null) {
        Position? fix;
        try {
          fix = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 8)));
        } catch (_) {
          if (mounted && _session == session) setState(() { _status = 'Waiting for GPS fix…'; });
        }
        if (!_visible || _session != session || await widget.service.authService.getToken() != token) { _stop(); return; }
        if (!_visible || _session != session) return;
        if (fix != null && fix.latitude.isFinite && fix.longitude.isFinite &&
            fix.accuracy.isFinite && fix.accuracy >= 0 && fix.accuracy <= 100000) {
          final captured = fix.timestamp.millisecondsSinceEpoch ~/ 1000;
          await _send(token, session, 'position', {'latitude': fix.latitude,
            'longitude': fix.longitude, 'accuracy': fix.accuracy, 'captured_at': captured});
        }
      }
      if (!_visible) return;
      final data = await widget.service.liveLocation(widget.alertId, token);
      if (!_visible || await widget.service.authService.getToken() != token) { _stop(); return; }
      if (data['state'] == 'resolved') { _stop(); _ended = true;
        setState(() { _canShare = false; _status = 'SOS resolved. Live sharing ended.'; }); return; }
      if (_session != null && data['own_state'] == 'not_sharing') _stop();
      final raw = widget.residentView ? data['responders'] : [data['reporter']];
      final age = DateTime.now().difference(started).inSeconds;
      final locations = <Map<String, dynamic>>[];
      var remaining = 30;
      if (raw is List) {
        for (final row in raw.whereType<Map>()) {
          final lat = row['latitude']; final lon = row['longitude']; final seconds = row['age_seconds'];
          if (lat is num && lon is num && seconds is num && lat.isFinite && lon.isFinite &&
              lat.abs() <= 90 && lon.abs() <= 180 && seconds >= 0 && seconds + age < 30) {
            locations.add(Map<String, dynamic>.from(row));
            remaining = min(remaining, 30 - seconds.ceil() - age);
          }
        }
      }
      _expiry?.cancel();
      if (locations.isNotEmpty) {
        _expiry = Timer(Duration(seconds: max(0, remaining)), () {
          if (mounted) setState(() { _locations = []; });
        });
      }
      setState(() { _canShare = data['can_share'] == true; _locations = locations;
        _status = _session != null ? (data['own_state'] == 'live' ? 'Sharing your current location' : 'Waiting for GPS fix…') :
          locations.isNotEmpty ? 'Live location available' : 'No live location available'; });
      if (_followLive && locations.isNotEmpty) {
        final row = locations.first;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _followLive && _locations.isNotEmpty) {
            try { _map.move(LatLng((row['latitude'] as num).toDouble(), (row['longitude'] as num).toDouble()), 16); } catch (_) { /* Map may not be attached yet. */ }
          }
        });
      }
    } catch (_) {
      if (mounted) { _stop(); setState(() { _canShare = false; _status = 'Live location unavailable. Reconnecting…'; }); }
    } finally { if (mounted) setState(() { _busy = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final recorded = widget.point;
    final firstLive = _locations.isEmpty ? null : LatLng(
      (_locations.first['latitude'] as num).toDouble(),
      (_locations.first['longitude'] as num).toDouble());
    final center = recorded ?? firstLive;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        ChoiceChip(label: const Text('Map'), selected: !_satellite,
          onSelected: (_) => setState(() => _satellite = false)),
        ChoiceChip(label: const Text('Satellite'), selected: _satellite,
          onSelected: (_) => setState(() => _satellite = true)),
        if (_locations.isNotEmpty) FilterChip(label: const Text('Follow live'), selected: _followLive,
          onSelected: (value) => setState(() => _followLive = value)),
        if (!widget.resolved && !_ended && (_canShare || _session != null))
          OutlinedButton(onPressed: _session != null ? _stop : (_busy ? null : _start),
            child: Text(_session == null ? 'Share live location' : 'Stop sharing')),
      ]),
      if (!widget.resolved) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_status)),
      if (center != null) ...[
      ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(height: 250,
        child: FlutterMap(mapController: _map,
          options: MapOptions(initialCenter: center, initialZoom: 16, maxZoom: 18), children: [
          TileLayer(key: ValueKey(_satellite), urlTemplate: _satellite
            ? 'https://services.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'ph.tabangnow.dao', maxNativeZoom: 18),
          const DaoBoundaryLayer(),
          MarkerLayer(markers: [if (recorded != null) Marker(point: recorded, width: 48, height: 48,
            child: const Icon(Icons.location_pin, color: Color(0xFFDC2626), size: 44)),
            for (final row in _locations) Marker(point: LatLng((row['latitude'] as num).toDouble(),
              (row['longitude'] as num).toDouble()), width: 44, height: 44,
              child: Tooltip(message: '${row['role']} · ${row['responder_name']}',
                child: Icon(Icons.location_on, color: Theme.of(context).colorScheme.primary, size: 40))),
          ]),
        ]))),
      Text('${_satellite ? 'Imagery © Esri and contributors (recorded imagery)' : '© OpenStreetMap contributors'} · ${DaoBoundaryLayer.attribution}',
        style: Theme.of(context).textTheme.bodySmall),
      ] else const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('No recorded or live location available.')),
      for (final row in _locations) ListTile(dense: true,
        title: Text('${row['role']} · ${row['responder_name']}'),
        subtitle: const Text('Live position'),
        trailing: Wrap(children: [
          IconButton(icon: const Icon(Icons.my_location), tooltip: 'Center live position',
            onPressed: () => _map.move(LatLng((row['latitude'] as num).toDouble(), (row['longitude'] as num).toDouble()), 16)),
          IconButton(icon: const Icon(Icons.directions), tooltip: 'Navigate to current live position',
            onPressed: () async {
              final target = '${row['latitude']},${row['longitude']}';
              final uri = Uri.https('www.google.com', '/maps/dir/', {'api':'1', 'destination':target});
              try {
                if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
              } catch (_) { /* No navigation app available. */ }
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open navigation.')));
            }),
        ])),
      if (!widget.resolved) const Text('Sharing is optional and stops when you leave this screen. Map tiles are provided by external map services.'),
    ]);
  }
}
