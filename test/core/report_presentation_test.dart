import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/report_presentation.dart';

void main() {
  test('incident labels use the actual title, not reference or category', () {
    final record = <String, dynamic>{
      'record_key': 'incident:97',
      'record_label': 'Medical Emergency',
      'title': 'Medical Emergency',
      'type': 'Other',
      'preview_reference': 'INC-000097',
      'name': 'Actual Reporter',
    };
    expect(isIncidentReport(record), isTrue);
    expect(reportRecordLabel(record), 'Medical Emergency');
    expect(reportRecordSubtitle(record), isEmpty);
    record['title'] = 'Other';
    expect(reportRecordLabel(record), 'Medical Emergency');
    expect(reportRecordSubtitle(record), isEmpty);
    expect(record['preview_reference'], 'INC-000097');
    record.remove('record_label');
    record['title'] = 'INC-000097 - Medical Emergency';
    expect(reportRecordLabel(record), 'Medical Emergency');
    record['title'] = 'INC-000097 - Other';
    expect(reportRecordLabel(record), isEmpty);
    record['record_label'] = '';
    record['incident_title'] = 'Other';
    expect(reportRecordLabel(record), isEmpty);
    record['record_label'] = '  OTHER  ';
    expect(reportRecordLabel(record), isEmpty);
    record['record_label'] = 'Other medical condition';
    expect(reportRecordLabel(record), 'Other medical condition');
    record.remove('record_label');
    record.remove('incident_title');
    record['title'] = '';
    expect(reportRecordLabel(record), isEmpty);
  });

  test('SOS retains the reporter name without exposing its reference', () {
    final record = <String, dynamic>{
      'record_key': 'distress:11',
      'name': 'Actual Reporter',
      'title': 'SOS-20261205-000011',
    };
    expect(isIncidentReport(record), isFalse);
    expect(reportRecordLabel(record), 'Actual Reporter');
    expect(reportRecordSubtitle(record), isEmpty);
  });
}
