import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/services/background_notification_alert_service.dart';

void main() {
  TabangNowAlertTier tier(String type, String? alertTier) {
    final notificationData = <String, dynamic>{'type': type};
    if (alertTier != null) {
      notificationData['alert_tier'] = alertTier;
    }
    return TabangNowNotificationAlert.tierFromDataForTest(notificationData);
  }

  group('Laravel / Flutter Code Red tier parity', () {
    test('all approved Code Red categories override stale server tiers', () {
      for (final type in <String>[
        'announcement',
        'calamity',
        'mobile_emergency',
        'emergency',
        'incident',
        'incident_reported',
        'incident_message',
        'assigned_incident',
        'incident_assigned',
        'new_assigned_incident',
        'dispatch',
        'escalation',
      ]) {
        for (final sentTier in <String?>[null, 'critical', 'moderate', 'low']) {
          expect(tier(type, sentTier), TabangNowAlertTier.critical,
              reason: '$type must ring Code Red even when alert_tier=$sentTier');
        }
      }
    });

    test('version 2 current events ignore obsolete severity-based tiers', () {
      for (final type in ['announcement', 'incident', 'incident_reported', 'incident_message']) {
        for (final sent in ['critical', 'moderate', 'low']) {
          expect(TabangNowNotificationAlert.tierFromDataForTest({
            'type': type, 'audio_policy': '2', 'alert_tier': sent,
          }), TabangNowAlertTier.critical);
        }
      }
      expect(TabangNowNotificationAlert.tierFromDataForTest({
        'type': 'incident_status_update', 'audio_policy': '2', 'alert_tier': 'critical',
      }), TabangNowAlertTier.moderate);
    });

    test('only earlier retained UUIDs preserve their original issued tier', () {
      final data = <String, dynamic>{
        'type': 'incident_status_update', 'audio_policy': '2',
        'audio_retained': '1', 'alert_tier': 'critical',
      };
      expect(TabangNowNotificationAlert.tierFromDataForTest(data), TabangNowAlertTier.critical);
      data['audio_suppressed'] = '1';
      expect(TabangNowNotificationAlert.tierFromDataForTest(data), TabangNowAlertTier.silent);
    });

    test('routine messages stay non-Red', () {
      for (final type in <String>[
        'user_registration',
        'resident_complaint',
        'community_problem',
        'account_deactivated',
        'resident_complaint_update',
        'account_activated',
        'unknown_future_notification',
      ]) {
        expect(tier(type, 'critical'), TabangNowAlertTier.moderate,
            reason: '$type must not impersonate Code Red');
        expect(tier(type, 'moderate'), TabangNowAlertTier.moderate);
        expect(tier(type, 'low'), TabangNowAlertTier.low);
        expect(tier(type, null), TabangNowAlertTier.low);
      }
    });

    test('self receipts and explicitly suppressed Code Red are silent', () {
      expect(tier('mobile_emergency_received', 'low'), TabangNowAlertTier.silent);
      expect(tier('mobile_emergency_received', 'critical'), TabangNowAlertTier.silent);
      for (final type in ['mobile_emergency', 'incident_message', 'announcement']) {
        expect(TabangNowNotificationAlert.tierFromDataForTest({
          'type': type, 'alert_tier': 'silent', 'audio_suppressed': '1',
        }), TabangNowAlertTier.silent);
        expect(TabangNowNotificationAlert.tierFromDataForTest({
          'type': type, 'alert_tier': 'critical', 'audio_suppressed': '0',
        }), TabangNowAlertTier.critical);
      }
    });

    test('chat and status types override stale tiers without Code Red', () {
      const expected = <String, TabangNowAlertTier>{
        'staff_chat': TabangNowAlertTier.moderate,
        'incident_update': TabangNowAlertTier.moderate,
        'incident_updated': TabangNowAlertTier.moderate,
        'incident_status_update': TabangNowAlertTier.moderate,
        'mobile_emergency_acknowledged': TabangNowAlertTier.moderate,
        'tanod_alert': TabangNowAlertTier.moderate,
        'tanod_task': TabangNowAlertTier.moderate,
        'tanod_task_assigned': TabangNowAlertTier.moderate,
        'task_assigned': TabangNowAlertTier.moderate,
        'mobile_emergency_resolved': TabangNowAlertTier.low,
        'status_update': TabangNowAlertTier.low,
        'resolved': TabangNowAlertTier.low,
        'tanod_task_update': TabangNowAlertTier.low,
        'tanod_task_response': TabangNowAlertTier.low,
        'task_update': TabangNowAlertTier.low,
      };
      for (final entry in expected.entries) {
        for (final sent in <String?>[null, 'critical', 'moderate', 'low']) {
          expect(tier(entry.key, sent), entry.value, reason: entry.key);
        }
        expect(tier(entry.key, 'silent'), TabangNowAlertTier.silent);
      }
      expect(tier('incident_message', 'silent'), TabangNowAlertTier.silent);
    });

    test('retired Case Management and internal types remain silent', () {
      for (final type in <String>[
        'case_created',
        'case_updated',
        'case_deleted',
        'system',
      ]) {
        expect(tier(type, 'silent'), TabangNowAlertTier.silent);
      }
    });
  });
}
