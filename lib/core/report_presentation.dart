bool isIncidentReport(Map<String, dynamic> record) =>
    (record['record_key']?.toString() ?? '').startsWith('incident:');

String reportRecordLabel(Map<String, dynamic> record) {
  String value(String key) => record[key]?.toString().trim() ?? '';
  if (isIncidentReport(record)) {
    // The live API may intentionally provide an empty label.
    String selected;
    if (record.containsKey('record_label')) {
      selected = value('record_label');
    } else if (record.containsKey('incident_title')) {
      selected = value('incident_title');
    } else {
      selected = value('title');
      final reference = value('preview_reference');
      final prefix = '$reference - ';
      if (reference.isNotEmpty && selected.startsWith(prefix)) {
        selected = selected.substring(prefix.length).trim();
      }
      // Older live API responses could contain a synthetic title.
      if (selected == 'Untitled Incident') {
        return '';
      }
    }
    return selected.toLowerCase() == 'other' ? '' : selected;
  }
  final label = value('record_label');
  if (label.isNotEmpty) {
    return label;
  }
  final name = value('name');
  return name.isEmpty ? 'Not identified' : name;
}

String reportRecordSubtitle(Map<String, dynamic> record) {
  if (isIncidentReport(record) ||
      (record['record_key']?.toString() ?? '').startsWith('distress:')) {
    return '';
  }
  final title = record['title']?.toString().trim() ?? '';
  final name = record['name']?.toString().trim() ?? '';
  return title == name ? '' : title;
}
