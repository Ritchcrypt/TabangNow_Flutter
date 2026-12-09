import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/app_capabilities.dart';
import 'package:tabangnow_flutter/core/app_role.dart';

void main() {
  test('Announcement publishing is limited to publishing roles', () {
    for (final role in AppRole.values) {
      final capabilities = AppCapabilities.forRole(role);
      final allowed = capabilities.allowsAny(const [
        AppCapability.manageAnnouncements,
        AppCapability.postAnnouncement,
      ]);
      expect(allowed, role == AppRole.admin);
      if (role == AppRole.deru || role == AppRole.official) {
        expect(capabilities.allows(AppCapability.manageAnnouncements), isFalse);
      }
    }
  });

  test('Normal announcement composer remains permission-checked without shortcut', () {
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    final list = File('lib/screens/announcements_screen.dart').readAsStringSync();
    expect(home, isNot(contains("tooltip: 'Quick Announcement'")));
    expect(home, isNot(contains('quickComposeRequested: _quickAnnouncementRequested')));
    expect(list, contains("permissions['can_create'] == true"));
    expect(list, contains('bool get _canPost => _apiCanCreate &&'));
    expect(list, isNot(contains('widget.onQuickComposeHandled?.call()')));
    expect(list, contains('if (!_canPost || _openingCreate) return;'));
    expect(RegExp(r'AnnouncementCreateScreen\(').allMatches(list).length, 1);
  });
}
