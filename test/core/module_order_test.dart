import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/module_order.dart';

void main() {
  test('saved order cannot restore retired or unauthorized modules', () {
    expect(reconcileModuleOrder(['dashboard', 'incidents', 'announcements'],
      ['tanodTasks', 'announcements', 'admin', 'announcements', 'dashboard']),
      ['announcements', 'dashboard', 'incidents']);
  });
  test('new authorized modules are appended in default order', () {
    expect(reconcileModuleOrder(['dashboard', 'incidents', 'officialRoster'], ['incidents']),
      ['incidents', 'dashboard', 'officialRoster']);
  });
}
