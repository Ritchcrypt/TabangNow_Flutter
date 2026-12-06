import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Official duty retains canonical barangay selection', () {
    final service = File('lib/services/official_roster_service.dart').readAsStringSync();
    expect(service, contains("'barangay_id': barangayId"));
    expect(service, contains("'on_duty': onDuty"));
    expect(File('lib/services/tanod_roster_service.dart').existsSync(), isFalse);
  });

  test('retired task service and screen are removed', () {
    expect(File('lib/services/tanod_task_service.dart').existsSync(), isFalse);
    expect(File('lib/screens/tanod_tasks_screen.dart').existsSync(), isFalse);
  });
}
