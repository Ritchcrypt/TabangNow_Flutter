import 'package:flutter_test/flutter_test.dart';

import 'package:tabangnow_flutter/core/app_capabilities.dart';
import 'package:tabangnow_flutter/core/app_module.dart';
import 'package:tabangnow_flutter/core/app_role.dart';
import 'package:tabangnow_flutter/core/module_registry.dart';

Set<AppModuleId> visible(AppRole role) {
  return ModuleRegistry.forRole(role).map((module) => module.id).toSet();
}

void main() {
  group('TabangNow global role access matrix', () {
    test('admin navigation stays administrative', () {
      final modules = visible(AppRole.admin);
      expect(modules, isNot(contains(AppModuleId.officialRoster)));

      expect(
        modules,
        containsAll(<AppModuleId>{
          AppModuleId.dashboard,
          AppModuleId.incidents,
          AppModuleId.announcements,
          AppModuleId.emergencyHotlines,
          AppModuleId.residentComplaints,
          AppModuleId.barangayMap,
          AppModuleId.reports,
          AppModuleId.userManagement,
          AppModuleId.activityLogs,
        }),
      );
    });

    test('official does not inherit admin/tanod-only modules', () {
      final modules = visible(AppRole.official);

      expect(modules, contains(AppModuleId.dashboard));
      expect(modules, contains(AppModuleId.incidents));
      expect(modules, contains(AppModuleId.officialRoster));
      expect(modules, contains(AppModuleId.announcements));
      expect(modules, contains(AppModuleId.emergencyHotlines));
      expect(modules, contains(AppModuleId.residentComplaints));
      expect(modules, contains(AppModuleId.barangayMap));

      expect(modules, isNot(contains(AppModuleId.reports)));
      expect(modules, isNot(contains(AppModuleId.userManagement)));
      expect(modules, isNot(contains(AppModuleId.activityLogs)));
    });

    test('retired role cannot access any module or capability', () {
      expect(visible(AppRole.tanod), isEmpty);
      expect(AppRole.tanod.isSupported, isFalse);
      for (final capability in AppCapability.values) {
        expect(AppCapabilities.forRole(AppRole.tanod).allows(capability), isFalse);
      }
      for (final module in AppModuleId.values) {
        expect(ModuleRegistry.canAccess(AppRole.tanod, module), isFalse);
      }
    });

    test('resident stays resident-scoped', () {
      final modules = visible(AppRole.resident);

      expect(
        modules,
        containsAll(<AppModuleId>{
          AppModuleId.dashboard,
          AppModuleId.incidents,
          AppModuleId.residentComplaints,
          AppModuleId.announcements,
          AppModuleId.emergencyHotlines,
        }),
      );

      expect(modules, contains(AppModuleId.distressSignal));
      expect(AppCapabilities.forRole(AppRole.resident).allows(AppCapability.manageDistressSignal), isFalse);
      expect(modules, isNot(contains(AppModuleId.officialRoster)));
      expect(modules, isNot(contains(AppModuleId.barangayMap)));
      expect(modules, isNot(contains(AppModuleId.reports)));
      expect(modules, isNot(contains(AppModuleId.userManagement)));
      expect(modules, isNot(contains(AppModuleId.activityLogs)));
    });

    test('incident action limitations mirror website policy', () {
      final admin = AppCapabilities.forRole(AppRole.admin);
      final official = AppCapabilities.forRole(AppRole.official);
      final tanod = AppCapabilities.forRole(AppRole.tanod);
      final resident = AppCapabilities.forRole(AppRole.resident);

      expect(admin.allows(AppCapability.assignIncident), isTrue);
      expect(admin.allows(AppCapability.deleteIncident), isTrue);

      expect(official.allows(AppCapability.assignIncident), isFalse);
      expect(official.allows(AppCapability.deleteIncident), isFalse);
      expect(official.allows(AppCapability.escalateIncident), isTrue);

      expect(tanod.allows(AppCapability.createIncident), isFalse);
      expect(tanod.allows(AppCapability.updateIncident), isFalse);
      expect(tanod.allows(AppCapability.assignIncident), isFalse);

      expect(resident.allows(AppCapability.createIncident), isTrue);
      expect(resident.allows(AppCapability.updateIncident), isFalse);
      expect(resident.allows(AppCapability.deleteIncident), isFalse);
    });

    test('branding management remains admin-only', () {
      expect(
        ModuleRegistry.canAccess(AppRole.admin, AppModuleId.systemBranding),
        isTrue,
      );

      for (final role in <AppRole>[
        AppRole.official,
        AppRole.tanod,
        AppRole.resident,
        AppRole.unknown,
      ]) {
        expect(
          ModuleRegistry.canAccess(role, AppModuleId.systemBranding),
          isFalse,
        );
      }
    });

    test('unknown roles receive no modules', () {
      expect(ModuleRegistry.forRole(AppRole.unknown), isEmpty);
    });
  });
}
