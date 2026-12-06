import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('incident form derives title and location and uses shared templates', () {
    final form = File('lib/screens/report_incident_screen.dart').readAsStringSync();
    expect(form, contains("data['description_presets']"));
    expect(form, contains('_applyCategoryDescription(value)'));
    expect(form, contains('title: _selectedName(_categories, _categoryId)'));
    expect(form, contains('if (_selectedPoint == null)'));
    expect(form, isNot(contains('_titleController')));
    expect(form, isNot(contains('_locationController')));
    expect(form, isNot(contains('_ReminderCard')));
  });
  test('SOS type removes mandatory additional typing without removing guest access', () {
    final form = File('lib/widgets/global_sos_overlay.dart').readAsStringSync();
    expect(form, contains('Additional details (optional)'));
    expect(form, contains('return _emergencyType == null ?'));
    expect(form, contains('_service.prefillIdentity().timeout('));
    expect(form, contains('_acquireLocation();'));
    expect(form, contains('controller: _nameController'));
    expect(form, contains('controller: _mobileController'));
  });
  test('local permission is independent of Firebase initialization', () {
    final source = File('lib/services/native_push_service.dart').readAsStringSync();
    final start = source.indexOf('Future<void> initialize() async');
    final permission = source.indexOf('TabangNowNotificationAlert.requestNotificationPermission()', start);
    final firebase = source.indexOf('Firebase.initializeApp(', start);
    expect(permission, greaterThan(start));
    expect(firebase, greaterThan(permission));
    final audio = File('lib/services/background_notification_alert_service.dart').readAsStringSync();
    expect(audio, contains('Android notifications blocked'));
    expect(audio, contains('Duplicate event ignored'));
  });
}
