import 'package:flutter/material.dart';

import '../core/app_role.dart';
import '../widgets/global_sos_overlay.dart';
import '../services/auth_service.dart';
import 'emergency_type_directory_screen.dart';
import '../services/distress_signal_service.dart';
import 'distress_signal_detail_screen.dart';

class DistressSignalScreen extends StatefulWidget {
  const DistressSignalScreen({
    super.key,
    required this.authService,
    required this.user,
  });

  final AuthService authService;
  final Map<String, dynamic> user;

  @override
  State<DistressSignalScreen> createState() => _DistressSignalScreenState();
}

class _DistressSignalScreenState extends State<DistressSignalScreen> {
  late final DistressSignalService _service;
  bool get _resident => AppRoleX.fromRaw(widget.user['role']?.toString() ?? '') == AppRole.resident;
  bool get _canDelete => !_resident;
  bool get _admin => AppRoleX.fromRaw(widget.user['role']?.toString() ?? '') == AppRole.admin;

  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _searchField = 'all';
  String _status = '';
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  bool _deleting = false;
  String? _error;
  List<Map<String, dynamic>> _alerts = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _service = DistressSignalService(authService: widget.authService);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    if (_loading || _deleting) {
      return;
    }
    _query = _searchController.text.trim();
    _page = 1;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      var result = await _service.index(page: _page, query: _query, status: _status, searchField: _searchField, residentView: _resident);
      if (!mounted) {
        return;
      }
      if (result.currentPage > result.lastPage) {
        result = await _service.index(page: result.lastPage, query: _query, status: _status, searchField: _searchField, residentView: _resident);
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _alerts = result.alerts;
        _page = result.currentPage;
        _lastPage = result.lastPage;
        _total = result.total;
        _loading = false;
      });
    } on AuthException catch (exception) {
      if (!mounted) {
        return;
      }

      setState(() {
        _loading = false;
        _error = exception.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _loading = false;
        _error = 'Unable to load distress signals.';
      });
    }
  }

  Future<void> _deleteAlert(Map<String, dynamic> alert) async {
    if (_deleting) {
      return;
    }

    final id = _asInt(alert['id']);
    if (id <= 0) {
      return;
    }

    final code = distressDisplayCode(alert);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete distress signal?'),
          content: Text(
            'Delete $code from the responder module? This cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _deleting = true;
    });

    try {
      await _service.delete(id);

      if (!mounted) {
        return;
      }

      setState(() {
        if (_alerts.length == 1 && _page > 1) {
          _page--;
        }
        _deleting = false;
      });
      await _load();
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Distress signal deleted.')),
        );
    } on AuthException catch (exception) {
      if (!mounted) {
        return;
      }

      setState(() {
        _deleting = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(exception.message)));
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _deleting = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Unable to delete distress signal.')),
        );
    }
  }

  Future<void> _deleteAll() async {
    if (_deleting || _alerts.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete all distress signals?'),
          content: const Text(
            'This removes all active, acknowledged, and resolved distress '
            'signals from the responder module. This cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),
              ),
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _deleting = true;
    });

    try {
      final deleted = await _service.deleteAll();

      if (!mounted) {
        return;
      }

      setState(() {
        _alerts = <Map<String, dynamic>>[];
        _page = 1;
        _lastPage = 1;
        _total = 0;
        _deleting = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              deleted == 1
                  ? '1 distress signal deleted.'
                  : '$deleted distress signals deleted.',
            ),
          ),
        );
    } on AuthException catch (exception) {
      if (!mounted) {
        return;
      }

      setState(() {
        _deleting = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(exception.message)));
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _deleting = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Unable to delete distress signals.')),
        );
    }
  }

  Future<void> _open(Map<String, dynamic> alert) async {
    final id = _asInt(alert['id']);

    if (id <= 0) {
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DistressSignalDetailScreen(
          authService: widget.authService,
          alertId: id,
          residentView: _resident,
        ),
      ),
    );

    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: <Widget>[
          Row(children: [
            Expanded(child: Text('Distress Signal', style: theme.textTheme.headlineSmall)),
            if (_admin) IconButton(
              tooltip: 'Manage emergency types',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(
                builder: (_) => EmergencyTypeDirectoryScreen(service: _service))),
            ),
          ]),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerRight, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB91C1C), foregroundColor: Colors.white),
            icon: const Icon(Icons.sos_rounded), label: const Text('Report Distress Signal'),
            onPressed: _deleting ? null : () async {
              await GlobalSosOverlay.open(context);
              if (mounted) await _load();
            },
          )),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _searchField,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Search field'),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All fields')),
              DropdownMenuItem(value: 'name', child: Text('Name')),
              DropdownMenuItem(value: 'emergency', child: Text('Emergency')),
              DropdownMenuItem(value: 'number', child: Text('Mobile Number')),
              DropdownMenuItem(value: 'status', child: Text('Status')),
              DropdownMenuItem(value: 'triggered', child: Text('Triggered')),
            ],
            onChanged: _loading || _deleting ? null : (value) {
              if (value == null) return;
              setState(() => _searchField = value);
              _search();
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            maxLength: 255,
            enabled: !_deleting,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Search distress signals',
              counterText: '',
              suffixIcon: IconButton(
                tooltip: 'Search',
                onPressed: _deleting ? null : _search,
                icon: const Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButton<String>(
            value: _status,
            isExpanded: true,
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: '', child: Text('All statuses')),
              DropdownMenuItem(value: 'active', child: Text('Active')),
              DropdownMenuItem(value: 'acknowledged', child: Text('Acknowledged')),
              DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
            ],
            onChanged: _loading || _deleting ? null : (value) {
              if (value == null) {
                return;
              }
              _status = value;
              _query = _searchController.text.trim();
              _page = 1;
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (_canDelete && _alerts.isNotEmpty && _query.isEmpty && _status.isEmpty) ...<Widget>[
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: _deleting ? null : _deleteAll,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Delete All'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB91C1C),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_alerts.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: <Widget>[
                  Icon(Icons.notifications_none_rounded, size: 38),
                  SizedBox(height: 10),
                  Text(
                    'No matching distress signals.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            )
          else
            ..._alerts.map(
              (alert) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DistressSignalCard(
                  alert: alert,
                  deleting: _deleting,
                  onTap: () {
                    if (!_deleting) {
                      _open(alert);
                    }
                  },
                  onDelete: _canDelete ? () => _deleteAlert(alert) : null,
                ),
              ),
            ),
          if (_lastPage > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                IconButton(
                  tooltip: 'Previous page',
                  onPressed: _page <= 1 || _deleting ? null : () {
                    _page--;
                    _load();
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Flexible(child: Text('$_page / $_lastPage · $_total records')),
                IconButton(
                  tooltip: 'Next page',
                  onPressed: _page >= _lastPage || _deleting ? null : () {
                    _page++;
                    _load();
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DistressSignalCard extends StatelessWidget {
  const _DistressSignalCard({
    required this.alert,
    required this.deleting,
    required this.onTap,
    required this.onDelete,
  });

  final Map<String, dynamic> alert;
  final bool deleting;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _text(alert['status'], 'active').toLowerCase();
    final statusColor = switch (status) {
      'resolved' => const Color(0xFF047857),
      'acknowledged' => const Color(0xFFD97706),
      _ => const Color(0xFFDC2626),
    };
    final locationSource = _text(alert['location_source'], 'current');

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      distressDisplayCode(alert),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (onDelete != null) IconButton(
                    onPressed: deleting ? null : onDelete,
                    tooltip: 'Delete distress signal',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _text(
                  alert['emergency_details'],
                  'No emergency description available.',
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 7,
                children: <Widget>[
                  _Meta(
                    icon: Icons.phone_rounded,
                    text: _text(alert['contact_number'], 'No mobile number'),
                  ),
                  _Meta(
                    icon: Icons.location_on_outlined,
                    text: locationSource == 'last_known'
                        ? 'Last known location'
                        : 'Current GPS',
                  ),
                  _Meta(
                    icon: Icons.schedule_rounded,
                    text: distressReportedTime(alert),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _text(alert['display_name'], 'Unidentified mobile user'),
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'View',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          icon,
          size: 15,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

String _text(Object? value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

int _asInt(Object? value) {
  if (value is int) {
    return value;
  }

  return int.tryParse(value?.toString() ?? '') ?? 0;
}
