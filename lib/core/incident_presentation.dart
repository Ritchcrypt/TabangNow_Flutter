/// The API retains its historical assigned_tanod key for existing clients.
String incidentResponseOfficial(Map<String, dynamic> incident) {
  final assigned = incident['assigned_tanod'];
  final name = assigned is Map ? assigned['name']?.toString().trim() : null;
  if (name != null && name.isNotEmpty) return name;
  final id = int.tryParse(incident['assigned_to']?.toString() ?? '');
  return id != null && id > 0 ? 'Official #$id' : 'Unassigned';
}
