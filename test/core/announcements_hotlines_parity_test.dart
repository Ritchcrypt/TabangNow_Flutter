import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Announcements full parity screen is wired', () {
    final home = File('lib/screens/home_screen.dart').readAsStringSync();

    final screen = File(
      'lib/screens/announcements_screen.dart',
    ).readAsStringSync();

    final form = File(
      'lib/screens/announcement_create_screen.dart',
    ).readAsStringSync();

    for (final marker in <String>[
      "import 'announcements_screen.dart';",
      'AnnouncementsScreen(',
      'GlobalThemeButton(',
      'GlobalNotificationBell(',
    ]) {
      expect(home, contains(marker));
    }

    for (final marker in <String>[
      'Community Announcements',
      'Post Announcement',
      'Weather Feed',
      'Inactive',
      'Calamity Mode',
      'Delete',
      'Load More',
    ]) {
      expect(screen, contains(marker));
    }

    for (final marker in <String>[
      'Select Announcement',
      'Announcement name',
      "labelText: 'Content'",
      'Add announcement template',
      'Remove selected template',
      'Audience',
      'Activate Calamity Mode',
      'Show in Weather & Disaster Feed',
      'Post Announcement',
    ]) {
      expect(form, contains(marker));
    }
    expect(form, isNot(contains("label: 'Category'")));
    expect(form, isNot(contains("label: 'Priority'")));
    expect(form, isNot(contains('_showInWeatherFeed = true;')));
    expect(screen, isNot(contains("announcement['category_label']")));
    expect(screen, isNot(contains("announcement['priority_label']")));
  });

  test('Announcement photo and published editing are authorized and separate from create', () {
    final service = File('lib/services/announcement_service.dart').readAsStringSync();
    final screen = File('lib/screens/announcements_screen.dart').readAsStringSync();
    final edit = File('lib/screens/announcement_edit_screen.dart').readAsStringSync();
    expect(service, contains('http.MultipartRequest'));
    expect(service, contains('/photo'));
    expect(service, contains('/edit'));
    expect(screen, contains("permissions['can_edit'] == true"));
    expect(screen, contains("permissions['can_attach_photo'] == true"));
    expect(screen, contains('onPressed: onEdit'));
    expect(screen, contains("tooltip: 'Edit published announcement'"));
    expect(screen, contains('onPressed: onDelete'));
    expect(screen, contains("tooltip: 'Delete announcement'"));
    expect(screen, isNot(contains("Text('Deactivate')")));
    expect(screen, isNot(contains("Text('Activate')")));
    expect(edit, contains('widget.service.update('));
    expect(edit, isNot(contains('barangay_ids')));
    expect(edit, isNot(contains('calamity_mode')));
  });

  test('Emergency Hotlines full parity screen is wired', () {
    final home = File('lib/screens/home_screen.dart').readAsStringSync();

    final screen = File(
      'lib/screens/emergency_hotlines_screen.dart',
    ).readAsStringSync();

    for (final marker in <String>[
      "import 'emergency_hotlines_screen.dart';",
      'EmergencyHotlinesScreen(',
    ]) {
      expect(home, contains(marker));
    }

    for (final marker in <String>[
      'Emergency Hotlines',
      'Add Hotline',
      'Agency / Office Name',
      'Hotline Number',
      'Card Color',
      'Remove hotline',
      "Uri(scheme: 'tel', path: _dialNumber)",
      'LaunchMode.externalApplication',
      "tooltip: 'Copy number'",
    ]) {
      expect(screen, contains(marker));
    }
  });

  test('Services expose management endpoints', () {
    final announcements = File(
      'lib/services/announcement_service.dart',
    ).readAsStringSync();

    final hotlines = File(
      'lib/services/emergency_hotline_service.dart',
    ).readAsStringSync();

    expect(announcements, contains('/api/v1/announcements'));
    expect(announcements, contains('/toggle'));
    expect(announcements, contains('activate_calamity_mode'));
    expect(announcements, contains('show_in_weather_feed'));

    expect(hotlines, contains('/api/v1/emergency-hotlines'));
    expect(hotlines, contains('agency_name'));
    expect(hotlines, contains('hotline_number'));
  });

  test('Development bypass is not replaced with login UI', () {
    final gate = File('lib/screens/dev_session_gate.dart');

    if (!gate.existsSync()) {
      return;
    }

    final text = gate.readAsStringSync();

    expect(text, isNot(contains('return const LoginScreen()')));

    expect(text, isNot(contains('Open Login')));
  });
}
