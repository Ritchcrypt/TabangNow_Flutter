import 'package:flutter/material.dart';

class SearchableBarangayPicker extends StatefulWidget {
  const SearchableBarangayPicker({super.key, required this.options,
    required this.selectedId});

  final Map<int, String> options;
  final int? selectedId;

  @override
  State<SearchableBarangayPicker> createState() => _SearchableBarangayPickerState();
}

class _SearchableBarangayPickerState extends State<SearchableBarangayPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matches = widget.options.entries.where((entry) =>
      entry.value.toLowerCase().contains(_query.trim().toLowerCase())).toList();
    return AlertDialog(
      title: const Text('Barangay of residence'),
      content: SizedBox(
        width: 360,
        height: 300,
        child: Column(children: [
          TextField(
            decoration: const InputDecoration(labelText: 'Search barangay',
              prefixIcon: Icon(Icons.search)),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Expanded(child: matches.isEmpty
            ? const Center(child: Text('No matching barangays.'))
            : ListView.builder(itemCount: matches.length,
                itemBuilder: (context, index) {
                  final entry = matches[index];
                  return ListTile(
                    title: Text(entry.value),
                    selected: entry.key == widget.selectedId,
                    trailing: entry.key == widget.selectedId
                      ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(context).pop(entry.key),
                  );
                })),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'))],
    );
  }
}
