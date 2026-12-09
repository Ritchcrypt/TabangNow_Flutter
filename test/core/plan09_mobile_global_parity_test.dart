import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/presence_label.dart';
import 'package:tabangnow_flutter/core/app_role.dart';
import 'package:tabangnow_flutter/core/app_capabilities.dart';

void main() {
  test('presence reports actual server last-seen time', () {
    final now = DateTime.utc(2026, 12, 9, 10);
    expect(presenceLabel(online: false, lastSeen: '2026-12-09T09:30:00Z', now: now), 'Last online 30 min ago');
    expect(presenceLabel(online: true, lastSeen: null, now: now), 'Online now');
    expect(presenceLabel(online: false, lastSeen: null, now: now), 'Offline');
  });
  test('DERU retains operational read-only announcement permissions', () {
    final caps = AppCapabilities.forRole(AppRole.deru);
    expect(caps.allows(AppCapability.viewBarangayMap), isTrue);
    expect(caps.allows(AppCapability.viewOfficialRoster), isTrue);
    expect(caps.allows(AppCapability.viewAnnouncements), isTrue);
    expect(caps.allows(AppCapability.manageAnnouncements), isFalse);
    expect(caps.allows(AppCapability.manageEmergencyHotlines), isFalse);
  });
  test('actual login route and scroll panels use common widgets', () {
    expect(File('lib/screens/auth_gate.dart').readAsStringSync(), contains('body: PublicAuthBackground('));
    for (final name in ['home', 'reports']) {
      expect(File('lib/screens/${name}_screen.dart').readAsStringSync(), contains('RecordScrollPanel('));
    }
    expect(File('lib/screens/home_screen.dart').readAsStringSync(), isNot(contains('Automatic Weather Advisory')));
  });
}
