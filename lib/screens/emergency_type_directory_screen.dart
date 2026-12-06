import 'package:flutter/material.dart';

import '../services/distress_signal_service.dart';

class EmergencyTypeDirectoryScreen extends StatefulWidget {
  const EmergencyTypeDirectoryScreen({super.key, required this.service});
  final DistressSignalService service;

  @override
  State<EmergencyTypeDirectoryScreen> createState() => _EmergencyTypeDirectoryScreenState();
}

class _EmergencyTypeDirectoryScreenState extends State<EmergencyTypeDirectoryScreen> {
  final _label = TextEditingController();
  Map<String, String> _types = {};
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _load() => _run(widget.service.emergencyTypes);

  Future<void> _run(Future<Map<String, String>> Function() operation) async {
    setState(() { _busy = true; _error = null; });
    try {
      final result = await operation();
      if (!mounted) return;
      setState(() { _types = result; _busy = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = error.toString(); _busy = false; });
    }
  }

  Future<void> _add() async {
    final value = _label.text.trim();
    if (_busy || value.isEmpty) return;
    await _run(() => widget.service.manageEmergencyType(action: 'add', value: value));
    if (mounted && _error == null) _label.clear();
  }

  Future<void> _remove(MapEntry<String, String> entry) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Remove emergency type?'),
      content: Text('Remove ${entry.value} from new reports? Existing reports remain unchanged.'),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Remove'))],
    ));
    if (!mounted || confirmed != true || _busy) return;
    await _run(() => widget.service.manageEmergencyType(action: 'remove', value: entry.key));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Emergency Types'), actions: [
      IconButton(tooltip: 'Refresh', onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
    ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      TextField(controller: _label, enabled: !_busy, maxLength: 100,
        decoration: const InputDecoration(labelText: 'Emergency type')),
      FilledButton(onPressed: _busy ? null : _add, child: const Text('Add')),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      for (final entry in _types.entries) ListTile(title: Text(entry.value), trailing: IconButton(
        tooltip: 'Remove ${entry.value}', onPressed: _busy ? null : () => _remove(entry),
        icon: const Icon(Icons.delete_outline))),
    ]),
  );
}
