import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/core/activity_log_presentation.dart';

void main() {
  test('agency directory uses website wording without duplicate description', () {
    final log = <String, dynamic>{
      'event': 'incident.agency_directory_updated',
      'event_label': 'Incident Agency Directory Updated',
      'description': 'Website escalation agency directory updated.',
    };
    expect(activityEventLabel(log), 'Escalation Agencies Updated');
    expect(activityDisplayDescription(log), isNull);
    expect(log['event'], 'incident.agency_directory_updated');
  });

  test('ordinary events retain labels and descriptions, with legacy fallback', () {
    final log = <String, dynamic>{
      'event': 'incident.status_updated',
      'event_label': 'Incident Status Updated',
      'description': 'Updated status.',
    };
    expect(activityEventLabel(log), 'Incident Status Updated');
    expect(activityDisplayDescription(log), 'Updated status.');
    log['display_description'] = null;
    expect(activityDisplayDescription(log), isNull);
  });
}
