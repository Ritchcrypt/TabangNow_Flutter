class MobileAudioPulse {
  static const int _windowMs = 5 * 60 * 1000;
  MobileAudioPulse({int Function()? startupElapsedMs})
    : _startupElapsedMs = startupElapsedMs ?? _elapsedClock();

  static int Function() _elapsedClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsedMilliseconds;
  }

  final int Function() _startupElapsedMs;
  int? _startedAt;
  final Map<String, int> _seen = <String, int>{};
  final Map<String, int> _retryCounts = <String, int>{};

  // A short first-pulse overlap catches alerts delivered while the app starts.
  // The persistent notification arbiter deduplicates events already rendered by FCM.
  List<Map<String, dynamic>> consume(Map<String, dynamic> data) {
    final now = _integer(data['audio_server_time_ms']);
    final raw = data['mobile_audio_events'];
    if (now <= 0 || raw is! List) return const [];
    final overlap = (10000 + _startupElapsedMs()).clamp(10000, _windowMs).toInt();
    _startedAt ??= now - overlap;
    _seen.removeWhere((_, issued) => issued < now - _windowMs);
    _retryCounts.removeWhere((key, _) => !_seen.containsKey(key));
    final events = <Map<String, dynamic>>[];
    for (final item in raw.whereType<Map>()) {
      final event = Map<String, dynamic>.from(item);
      final key = event['audio_event']?.toString().trim() ?? '';
      final issued = _integer(event['issued_at_ms']);
      final tier = event['alert_tier']?.toString();
      if (key.isEmpty || _integer(event['notification_id']) <= 0 ||
          issued <= 0 || issued < now - _windowMs || issued > now + 1000 ||
          !const {'critical', 'moderate', 'low'}.contains(tier) ||
          event['audio_suppressed']?.toString() == '1' ||
          event['type'] == 'mobile_emergency_received') {
        continue;
      }
      if (_seen.containsKey(key) && !_retryCounts.containsKey(key)) continue;
      if (_seen.containsKey(key) && _retryCounts[key]! <= 0) continue;
      if (_seen.containsKey(key)) {
        _retryCounts[key] = 0;
      }
      _seen[key] = issued;
      if (issued >= _startedAt!) {
        events.add(event);
      }
    }
    events.sort((a, b) => _integer(a['issued_at_ms']).compareTo(_integer(b['issued_at_ms'])));
    return events;
  }

  // One retry per event after a local presentation failure, not after success.
  // Retain its original seen timestamp so the normal history window still applies.
  void retryFailed(Map<String, dynamic> event) {
    final key = event['audio_event']?.toString().trim() ?? '';
    if (_seen.containsKey(key) && !_retryCounts.containsKey(key)) {
      _retryCounts[key] = 1;
    }
  }

  static int _integer(Object? value) => int.tryParse(value?.toString() ?? '') ?? 0;
}
