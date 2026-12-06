String activityEventLabel(Map<String, dynamic> log) {
  final event = log['event']?.toString() ?? '';
  if (event == 'incident.agency_directory_updated') {
    return 'Escalation Agencies Updated';
  }
  final label = log['event_label']?.toString().trim() ?? '';
  if (label.isNotEmpty) {
    return label;
  }
  return event.isEmpty ? 'Activity Log' : event;
}

String? activityDisplayDescription(Map<String, dynamic> log) {
  if (log['event'] == 'incident.agency_directory_updated') {
    return null;
  }
  final value = log.containsKey('display_description')
      ? log['display_description']
      : log['description'];
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}
