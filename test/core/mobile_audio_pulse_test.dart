import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/mobile_audio_pulse.dart';

Map<String, dynamic> event(String key, int time, {String tier = 'low', String type = 'staff_chat'}) => {
  'audio_event': key, 'issued_at_ms': time, 'alert_tier': tier,
  'notification_id': 1, 'type': type, 'audio_suppressed': '0',
};
Map<String, dynamic> pulse(int time, List<Map<String, dynamic>> events) => {
  'audio_server_time_ms': time, 'mobile_audio_events': events,
};
void main() {
  test('old history stays quiet, every new eligible event is returned once', () {
    final cursor = MobileAudioPulse(startupElapsedMs: () => 0);
    final old = event('old', 999);
    expect(cursor.consume(pulse(11000, [old])), isEmpty);
    final first = event('first', 11001);
    final second = event('second', 11002, tier: 'critical', type: 'incident_message');
    expect(cursor.consume(pulse(11003, [second, old, first])), [first, second]);
    expect(cursor.consume(pulse(11004, [first, second])), isEmpty);
    expect(cursor.consume(pulse(11005, [event('renewed', 11005)])), hasLength(1));
  });
  test('an event inserted after initial server-time sample is not swallowed', () {
    final cursor = MobileAudioPulse(startupElapsedMs: () => 0);
    final fresh = event('concurrent', 11001);
    expect(cursor.consume(pulse(11000, [event('old', 999), fresh])), [fresh]);
    expect(cursor.consume(pulse(11002, [fresh])), isEmpty);
  });
  test('startup overlap catches events immediately before the first pulse', () {
    final cursor = MobileAudioPulse(startupElapsedMs: () => 0);
    final fresh = event('startup', 10999);
    expect(cursor.consume(pulse(11000, [fresh])), [fresh]);
    expect(cursor.consume(pulse(11001, [fresh])), isEmpty);
  });
  test('slow startup does not silently discard a recent alert', () {
    final cursor = MobileAudioPulse(startupElapsedMs: () => 30000);
    final duringStartup = event('startup-delay', 30000);
    expect(cursor.consume(pulse(60000, [duringStartup])), [duringStartup]);
    expect(cursor.consume(pulse(60001, [duringStartup])), isEmpty);
  });
  test('failed local presentation can retry once without replaying history', () {
    final cursor = MobileAudioPulse(startupElapsedMs: () => 0);
    cursor.consume(pulse(1000, []));
    final pending = event('retry', 1001);
    expect(cursor.consume(pulse(1002, [pending])), [pending]);
    cursor.retryFailed(pending);
    expect(cursor.consume(pulse(1003, [pending])), [pending]);
    cursor.retryFailed(pending);
    expect(cursor.consume(pulse(1004, [pending])), isEmpty);
  });
  test('silent, own receipts, invalid and pre-session events are excluded', () {
    final cursor = MobileAudioPulse(startupElapsedMs: () => 0);
    expect(cursor.consume({}), isEmpty);
    cursor.consume(pulse(11000, []));
    expect(cursor.consume(pulse(11005, [
      event('old', 999), event('silent', 11001, tier: 'silent'),
      event('receipt', 11001, type: 'mobile_emergency_received'),
      event('', 11001), {...event('bad', 11002), 'notification_id': 0},
      {...event('muted', 11003), 'audio_suppressed': '1'},
    ])), isEmpty);
  });
}
