import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/app_module.dart';
import 'package:tabangnow_flutter/core/app_capabilities.dart';
import 'package:tabangnow_flutter/core/app_role.dart';

void main() {
  test('retired operational alert and response task implementations are absent', () {
    for (final path in [
      'lib/screens/tanod_alerts_screen.dart',
      'lib/services/tanod_alert_service.dart',
      'lib/screens/tanod_tasks_screen.dart',
      'lib/services/tanod_task_service.dart',
    ]) {
      expect(File(path).existsSync(), isFalse, reason: path);
    }
    expect(AppModuleId.values.map((id) => id.name), isNot(contains('tanodAlerts')));
    expect(AppModuleId.values.map((id) => id.name), isNot(contains('tanodTasks')));
    expect(AppCapability.values.map((id) => id.name), isNot(contains('manageTanodTasks')));
    expect(AppRole.admin.label, 'Admin');
    expect(AppRoleX.fromRaw('dao'), AppRole.official);
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    for (final target in ['tanodAlerts', 'tanodTasks']) {
      expect(home, contains("case '$target':"));
      expect(home, isNot(contains('_HomeModule.$target')));
    }
    final auth = File('lib/screens/auth_gate.dart').readAsStringSync();
    expect(RegExp(r'await _ensureSupportedRole\(user\);').allMatches(auth).length, 2);
  });
}
