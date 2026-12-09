import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/staff_chat_service.dart';

List<Map<String, dynamic>> _rows(dynamic value) => (value as List? ?? const []).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
int _id(Map<String, dynamic> row) => (row['id'] as num).toInt();

class StaffChatScreen extends StatefulWidget {
  const StaffChatScreen({super.key, required this.service, this.initialPeerId});
  final int? initialPeerId;
  final StaffChatService service;
  @override
  State<StaffChatScreen> createState() => _StaffChatScreenState();
}

class _StaffChatScreenState extends State<StaffChatScreen> with WidgetsBindingObserver {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _contacts = [];
  Timer? _timer;
  bool _foreground = true;
  bool _busy = false;
  bool _loading = true;
  bool _initialPeerOpened = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) unawaited(_refresh()); });
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => unawaited(_refresh()));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) unawaited(_refresh());
  }
  Future<void> _refresh() async {
    if (!mounted || !_foreground || _busy || ModalRoute.of(context)?.isCurrent == false) return;
    _busy = true;
    try {
      final data = await widget.service.contacts();
      if (mounted) {
        setState(() { _contacts = _rows(data['contacts']); _loading = false; _error = null; });
        if (!_initialPeerOpened && widget.initialPeerId != null) {
          final matches = _contacts.where((c) => _id(c) == widget.initialPeerId);
          if (matches.isNotEmpty && ModalRoute.of(context)?.isCurrent != false) {
            _initialPeerOpened = true;
            final contact = matches.first;
            unawaited(Navigator.of(context).push<void>(MaterialPageRoute<void>(
              builder: (_) => _Conversation(service: widget.service, contact: contact),
            )).then((_) { if (mounted) unawaited(_refresh()); }));
          }
        }
      }
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Unable to load staff contacts. Retry.'; });
    } finally { _busy = false; }
  }
  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final contacts = _contacts.where((c) => '${c['name']} ${c['role']}'.toLowerCase().contains(query)).toList();
    return Scaffold(appBar: AppBar(shape: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)), title: const Text('Staff Chat'), actions: [IconButton(tooltip: 'Refresh', onPressed: _refresh, icon: const Icon(Icons.refresh))]),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search staff'))),
        if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!)),
        if (_loading) const LinearProgressIndicator(),
        Expanded(child: contacts.isEmpty && !_loading ? const Center(child: Text('No staff contacts found.')) : ListView.builder(itemCount: contacts.length, itemBuilder: (context, index) {
          final contact = contacts[index];
          final unread = (contact['unread'] as num?)?.toInt() ?? 0;
          return ListTile(
            leading: _StaffAvatar(key: ValueKey('${_id(contact)}:${contact['photo_url']}'), service: widget.service, contact: contact),
            title: Text('${contact['name']}'),
            subtitle: Text('${contact['role']}${contact['online'] == true ? ' · Online' : ''}${contact['preview'] == null ? '' : '\n${contact['preview_mine'] == true ? 'You: ' : ''}${contact['preview']}'}', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: unread > 0 ? Badge(label: Text('$unread')) : null,
            onTap: () async {
              await Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => _Conversation(service: widget.service, contact: contact)));
              if (mounted) unawaited(_refresh());
            },
          );
        })),
      ])));
  }
}

class _StaffAvatar extends StatefulWidget {
  const _StaffAvatar({super.key, required this.service, required this.contact});
  final StaffChatService service;
  final Map<String, dynamic> contact;
  @override
  State<_StaffAvatar> createState() => _StaffAvatarState();
}
class _StaffAvatarState extends State<_StaffAvatar> {
  Future<Uint8List>? _photo;
  @override
  void initState() {
    super.initState();
    if (widget.contact['photo_url'] != null) _photo = widget.service.avatar(_id(widget.contact));
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(future: _photo, builder: (context, snapshot) {
    final data = snapshot.data;
    return CircleAvatar(child: data == null ? const Icon(Icons.person_outline) : ClipOval(child: Image.memory(data, width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.person_outline))));
  });
}

class _Conversation extends StatefulWidget {
  const _Conversation({required this.service, required this.contact});
  final StaffChatService service;
  final Map<String, dynamic> contact;
  @override
  State<_Conversation> createState() => _ConversationState();
}
class _ConversationState extends State<_Conversation> with WidgetsBindingObserver {
  final _input = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  Timer? _timer;
  bool _foreground = true;
  bool _busy = false;
  bool _sending = false;
  bool _clearing = false;
  bool _hasMore = false;
  bool _typing = false;
  bool _loading = true;
  String? _error;
  String? _sendError;
  bool _refreshPending = false;
  String? _retryBody;
  String? _retryToken;
  DateTime? _lastTyping;
  int get _peer => _id(widget.contact);
  bool get _visible => mounted && _foreground && ModalRoute.of(context)?.isCurrent != false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) unawaited(_refresh()); });
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => unawaited(_refresh()));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) unawaited(_refresh());
  }
  Future<void> _refresh({bool older = false}) async {
    if (!_visible || _clearing || (older && _messages.isEmpty)) return;
    if (_busy) {
      if (!older) {
        _refreshPending = true;
      }
      return;
    }
    _busy = true;
    try {
      final data = await widget.service.messages(_peer, before: older ? _id(_messages.first) : null);
      if (!_visible) return;
      final incoming = _rows(data['messages']);
      final hidden = (data['hidden_through_id'] as num?)?.toInt() ?? 0;
      final previous = _messages.where((m) => _id(m) > hidden).toList();
      // Avoid a silent gap when more than a page arrives between polls.
      final overlaps = incoming.any((m) => previous.any((old) => _id(old) == _id(m)));
      final keep = older || incoming.isEmpty || overlaps;
      final merged = <int, Map<String, dynamic>>{if (keep) for (final m in previous) _id(m): m, for (final m in incoming) _id(m): m};
      final sorted = merged.values.toList()..sort((a,b) => _id(a).compareTo(_id(b)));
      setState(() {
        _messages = sorted;
        if (older || !overlaps || previous.isEmpty) _hasMore = data['has_more'] == true;
        _typing = data['typing'] == true; _loading = false; _error = null;
      });
      if (_visible && incoming.any((m) => m['mine'] != true && m['read'] != true)) {
        await widget.service.read(_peer, _id(incoming.first), _id(incoming.last));
      }
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Unable to refresh messages. Retry.'; });
    } finally {
      _busy = false;
      if (_refreshPending) {
        _refreshPending = false;
        if (_visible) {
          unawaited(_refresh());
        }
      }
    }
  }
  Future<void> _send() async {
    final body = _input.text.trim();
    if (!_visible || _sending || _clearing || body.isEmpty) return;
    if (_retryBody != body) { _retryBody = body; _retryToken = StaffChatService.newToken(); }
    setState(() { _sending = true; _sendError = null; });
    try {
      await widget.service.send(_peer, body, _retryToken!);
      if (!mounted) return;
      if (_input.text.trim() == body) _input.clear();
      _retryBody = null; _retryToken = null;
    } catch (_) {
      if (mounted) setState(() => _sendError = 'Message not confirmed. Tap Send to retry the same draft.');
    } finally {
      if (mounted) { setState(() => _sending = false); unawaited(_refresh()); }
    }
  }
  Future<void> _notifyTyping(String value) async {
    if (!_visible || _sending || _clearing) return;
    final now = DateTime.now();
    if (_lastTyping != null && now.difference(_lastTyping!) < const Duration(seconds: 3)) return;
    _lastTyping = now;
    try { await widget.service.typing(_peer, value.trim().isNotEmpty); } catch (_) { /* Expires on the server. */ }
  }
  Future<void> _clear() async {
    if (_busy || _sending || _clearing) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Clear conversation?'), content: const Text('Only your conversation history will be hidden. The other account keeps its messages.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear'))]));
    if (!mounted || confirmed != true || _busy || _sending) return;
    setState(() => _clearing = true);
    try {
      await widget.service.clear(_peer);
      if (mounted) setState(() { _messages = []; _hasMore = false; _error = null; _sendError = null; });
    } catch (_) { if (mounted) setState(() => _error = 'Unable to clear conversation. Retry.'); }
    finally { if (mounted) { setState(() => _clearing = false); unawaited(_refresh()); } }
  }
  @override
  void dispose() {
    _timer?.cancel(); _input.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(appBar: AppBar(shape: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)), title: Row(children: [_StaffAvatar(service: widget.service, contact: widget.contact), const SizedBox(width: 8), Expanded(child: Text('${widget.contact['name']}', overflow: TextOverflow.ellipsis))]), actions: [IconButton(tooltip: 'Clear my history', onPressed: _clearing || _sending ? null : _clear, icon: const Icon(Icons.delete_outline))]),
      body: SafeArea(child: Column(children: [
        if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: TextStyle(color: colors.error))),
        if (_sendError != null) Padding(padding: const EdgeInsets.all(8), child: Text(_sendError!, style: TextStyle(color: colors.error))),
        if (_loading || _clearing) const LinearProgressIndicator(),
        if (_hasMore) TextButton(onPressed: () => _refresh(older: true), child: const Text('Load older messages')),
        Expanded(child: _messages.isEmpty && !_loading ? const Center(child: Text('No messages yet.')) : ListView.builder(reverse: true, padding: const EdgeInsets.all(12), itemCount: _messages.length, itemBuilder: (context, index) {
          final message = _messages[_messages.length - 1 - index];
          final mine = message['mine'] == true;
          final time = DateTime.tryParse('${message['created_at']}')?.toLocal();
          return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(12), constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .75), decoration: BoxDecoration(color: mine ? colors.primaryContainer : colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            SelectableText('${message['body']}', style: TextStyle(color: mine ? colors.onPrimaryContainer : colors.onSurface)),
            const SizedBox(height: 4),
            Text('${time == null ? '' : '${time.month}/${time.day} ${TimeOfDay.fromDateTime(time).format(context)}'}${mine ? (message['read'] == true ? ' · Read' : ' · Sent') : ''}', style: Theme.of(context).textTheme.bodySmall),
          ])));
        })),
        if (_typing) const Padding(padding: EdgeInsets.all(6), child: Text('Typing…')),
        Padding(padding: const EdgeInsets.all(8), child: Row(children: [Expanded(child: TextField(controller: _input, enabled: !_sending && !_clearing, maxLength: 2000, minLines: 1, maxLines: 4, onChanged: (value) => unawaited(_notifyTyping(value)), decoration: const InputDecoration(hintText: 'Message', counterText: ''))), IconButton(tooltip: 'Send', onPressed: _sending || _clearing ? null : _send, icon: const Icon(Icons.send_rounded))])),
      ])));
  }
}
