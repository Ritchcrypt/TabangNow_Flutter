import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('December Reports exposes live categories and custom dates', () {
    final screen = File('lib/screens/reports_screen.dart').readAsStringSync();

    for (final metric in <String>[
      "'all': 'All records'", "'incidents': 'Total Incidents'", "'active': 'Active Incidents'",
      "'critical': 'Critical Incidents'", "'resolved': 'Resolved Incidents'",
      "'distress': 'Distress Signals / SOS'", "'feedback': 'Resident Feedback'",
      "'duty': 'Officials On Duty'",
    ]) {
      expect(screen, contains(metric));
    }
    expect(screen, isNot(contains('Tanod On Duty')));

    expect(screen, contains("_period = 'week'"));
    expect(screen, contains("_period == 'custom'"));
    expect(screen, contains('DateTimeRange'));
    expect(screen, contains('showDateRangePicker'));
  });

  test('Capstone 18 Reports removes user-facing Case Management report actions', () {
    final screen = File('lib/screens/reports_screen.dart').readAsStringSync();

    expect(screen, isNot(contains('Case PDF')));
    expect(screen, isNot(contains('Case Report')));
    expect(screen, isNot(contains('Cases Filed')));
    expect(screen, contains('Record Preview'));
    expect(screen, contains("Text('Download')"));
    expect(screen, isNot(contains("Text('Select Records PDF')")));
  });
}
