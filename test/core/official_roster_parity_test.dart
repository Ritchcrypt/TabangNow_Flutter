import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/app_module.dart';
import 'package:tabangnow_flutter/core/app_role.dart';
import 'package:tabangnow_flutter/core/module_registry.dart';

void main() {
  test('Official Roster is available to separate Official and DERU roles', () {
    for (final role in AppRole.values) {
      expect(ModuleRegistry.canAccess(role, AppModuleId.officialRoster), role == AppRole.official || role == AppRole.deru);
    }
  });
  test('retired roster implementation is absent and official endpoints are used', () {
    expect(File('lib/screens/tanod_roster_screen.dart').existsSync(), isFalse);
    final service = File('lib/services/official_roster_service.dart').readAsStringSync();
    expect(service, contains('/api/v1/official-roster/duty'));
    expect(service, isNot(contains('/api/v1/tanod-roster')));
    expect(service, contains("'on_duty': onDuty"));
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    expect(home, contains('OfficialRosterScreen('));
    expect(home, contains('GlobalNotificationBell('));
    expect(home, contains('GlobalThemeButton('));
    expect(home, contains("summary['officials_on_duty']"));
  });
}
