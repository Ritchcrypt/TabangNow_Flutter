import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/tabangnow_theme.dart';
import '../services/auth_service.dart';
import '../services/official_roster_service.dart';

class OfficialRosterScreen extends StatefulWidget {
  const OfficialRosterScreen({super.key, required this.authService,
    required this.user, required this.onOpenIncidents, required this.onOpenDistress});

  final AuthService authService;
  final Map<String, dynamic> user;
  final VoidCallback onOpenIncidents;
  final VoidCallback onOpenDistress;

  @override
  State<OfficialRosterScreen> createState() => _OfficialRosterScreenState();
}

class _OfficialRosterScreenState extends State<OfficialRosterScreen> {
  late final OfficialRosterService _service;
  Map<String, dynamic> _data = {};
  final Map<int, Future<Uint8List?>> _photos = {};
  bool _busy = true;
  bool _onDuty = false;
  int? _barangayId;
  int _page = 1;
  String? _error;

  bool get _isDeru => widget.user['role']?.toString().trim().toLowerCase() == 'deru';
  String get _rosterName => _isDeru ? 'DERU Roster' : 'Official Roster';
  bool get _allowed => const ['official', 'dao', 'deru'].contains(
    widget.user['role']?.toString().trim().toLowerCase());

  @override
  void initState() {
    super.initState();
    _service = OfficialRosterService(authService: widget.authService);
    if (_allowed) {
      _load(1);
    } else {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  int _number(dynamic value) => int.tryParse('$value') ?? 0;
  Map<String, dynamic> _map(dynamic value) => value is Map
      ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  List<Map<String, dynamic>> _rows(dynamic value) => value is List
      ? value.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList()
      : <Map<String, dynamic>>[];

  Future<void> _load(int page, {bool save = false}) async {
    if (!_allowed || !mounted) return;
    setState(() { _busy = true; _error = null; });
    try {
      if (save) await _service.setDuty(onDuty: _onDuty, barangayId: _barangayId);
      final result = await _service.roster(page: page);
      if (!mounted) return;
      final data = _map(result['data']);
      final mine = _map(data['mine']);
      setState(() {
        _data = data;
        _photos.clear();
        _page = _number(data['current_page']);
        _onDuty = mine['on_duty'] == true;
        _barangayId = int.tryParse('${mine['barangay_id']}');
      });
      if (save) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Duty status updated.')));
      }
    } on AuthException catch (e) {
      if (mounted) setState(() { _error = e.toString(); });
    } catch (_) {
      if (mounted) setState(() { _error = 'Unable to load $_rosterName. Please retry.'; });
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) return const Center(child: Text('Official Roster is available only to Official accounts.'));
    final theme = TabangNowTheme.of(context);
    final rows = _rows(_data['officials']);
    final barangays = _rows(_data['barangays']);
    final options = barangays.map((b) => _number(b['id'])).toSet();
    final total = _number(_data['total_officials']);
    final duty = _number(_data['on_duty_count']);
    return RefreshIndicator(
      onRefresh: () async { if (!_busy) await _load(_page); },
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(_rosterName, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: widget.onOpenIncidents, child: const Text('Incidents')),
            OutlinedButton(onPressed: widget.onOpenDistress, child: const Text('Distress Signal')),
          ]),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) ...[
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            OutlinedButton(onPressed: _busy ? null : () => _load(_page), child: const Text('Retry')),
          ],
          if (_data.isNotEmpty) ...[
            Wrap(spacing: 8, children: [
              Chip(label: Text(_isDeru ? 'Active DERU: $total' : 'Active officials: $total')),
              Chip(label: Text('On duty: $duty')),
              Chip(label: Text('Off duty: ${total - duty}')),
            ]),
            Card(color: theme.surface, child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(_onDuty ? 'On duty' : 'Off duty'),
                  value: _onDuty, onChanged: _busy ? null : (value) => setState(() => _onDuty = value)),
                DropdownButtonFormField<int>(
                  key: ValueKey(_barangayId),
                  initialValue: options.contains(_barangayId) ? _barangayId : 0,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Barangay'),
                  items: [
                    const DropdownMenuItem<int>(value: 0, child: Text('Use employee assignment')),
                    for (final b in barangays) DropdownMenuItem<int>(value: _number(b['id']), child: Text('${b['barangay_name']}')),
                  ],
                  onChanged: _busy ? null : (value) => setState(() => _barangayId = value == 0 ? null : value),
                ),
                const SizedBox(height: 10),
                FilledButton(onPressed: _busy ? null : () => _load(_page, save: true), child: const Text('Save duty status')),
              ]),
            )),
            if (rows.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(_isDeru ? 'No active DERU responders.' : 'No active officials.')),
            for (final row in rows) Card(color: theme.surface, child: ListTile(
              leading: ClipOval(child: SizedBox(width: 44, height: 44,
                child: row['has_photo'] == true
                    ? FutureBuilder<Uint8List?>(
                        future: _photos.putIfAbsent(_number(row['id']), () => _service.photo(_number(row['id']))),
                        builder: (context, snapshot) {
                          final bytes = snapshot.data;
                          return bytes == null ? const Icon(Icons.person) : Image.memory(bytes,
                            fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.person));
                        },
                      )
                    : const Icon(Icons.person))),
              title: Text('${row['name'] ?? ''}'),
              subtitle: Text('${row['barangay_name'] ?? 'Not assigned'}\n'
                  'Open incidents: ${_number(row['open_incidents'])} · Distress Signal: ${_number(row['distress_signals'])}'),
              isThreeLine: true,
              trailing: Text(row['on_duty'] == true ? 'On duty' : 'Off duty',
                style: TextStyle(color: row['on_duty'] == true
                    ? (theme.isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D)) : theme.textMuted)),
            )),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(tooltip: 'Previous page', onPressed: _busy || _page <= 1 ? null : () => _load(_page - 1), icon: const Icon(Icons.chevron_left)),
              Text('$_page / ${_number(_data['last_page'])}'),
              IconButton(tooltip: 'Next page', onPressed: _busy || _page >= _number(_data['last_page']) ? null : () => _load(_page + 1), icon: const Icon(Icons.chevron_right)),
            ]),
          ],
        ],
      ),
    );
  }
}
