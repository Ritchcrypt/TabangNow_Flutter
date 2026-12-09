import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/app_role.dart';
import 'package:tabangnow_flutter/core/app_module.dart';
import 'package:tabangnow_flutter/core/module_registry.dart';
import 'package:tabangnow_flutter/core/app_capabilities.dart';

void main() {
  test('DERU uses a separate role and limited current modules', () {
    final role = AppRoleX.fromRaw('deru');
    expect(role, AppRole.deru);
    expect(role.isSupported, isTrue);
    expect(role.label, 'DERU');
    expect(AppRole.admin.label, 'Admin');
    expect(AppRole.tanod.isSupported, isFalse);
    final modules = ModuleRegistry.forRole(role).map((m) => m.id).toSet();
    expect(modules, {AppModuleId.dashboard, AppModuleId.incidents,
      AppModuleId.distressSignal, AppModuleId.officialRoster, AppModuleId.announcements,
      AppModuleId.emergencyHotlines, AppModuleId.barangayMap});
    final caps = AppCapabilities.forRole(role);
    expect(caps.allows(AppCapability.createIncident), isTrue);
    expect(caps.allows(AppCapability.postAnnouncement), isFalse);
    expect(caps.allows(AppCapability.manageEmergencyHotlines), isFalse);
    expect(caps.allows(AppCapability.manageOfficialDuty), isTrue);
    expect(caps.allows(AppCapability.escalateIncident), isTrue);
    for (final c in [AppCapability.manageUsers, AppCapability.manageSystemBranding,
      AppCapability.viewActivityLogs, AppCapability.viewReports,
      AppCapability.assignIncident, AppCapability.deleteIncident,
      AppCapability.manageAnnouncements]) {
      expect(caps.allows(c), isFalse);
    }
  });
}
