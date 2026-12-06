import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/staff_chat_service.dart';
import '../screens/staff_chat_screen.dart';

class StaffChatButton extends StatefulWidget {
  const StaffChatButton({super.key, required this.authService});
  final AuthService authService;
  @override
  State<StaffChatButton> createState() => _StaffChatButtonState();
}

class _StaffChatButtonState extends State<StaffChatButton> with WidgetsBindingObserver {
  late final StaffChatService _service;
  Timer? _timer;
  int _unread = 0;
  bool _busy = false;
  bool _open = false;
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    _service = StaffChatService(authService: widget.authService);
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    unawaited(_refresh());
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => unawaited(_refresh()));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) unawaited(_refresh());
  }
  Future<void> _refresh() async {
    if (!mounted || !_foreground || _busy || _open) return;
    _busy = true;
    try {
      final data = await _service.contacts();
      if (mounted && _foreground && !_open) setState(() => _unread = (data['unread'] as num?)?.toInt() ?? 0);
    } catch (_) { /* The chat screen provides explicit request errors. */ }
    finally { _busy = false; }
  }
  Future<void> _show() async {
    if (_open) return;
    _open = true;
    try {
      await Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => StaffChatScreen(service: _service)));
    } finally {
      _open = false;
      if (mounted) unawaited(_refresh());
    }
  }
  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _service.close();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Staff Chat', onPressed: _show,
    icon: Badge(isLabelVisible: _unread > 0, label: Text(_unread > 99 ? '99+' : '$_unread'), child: const Icon(Icons.chat_bubble_outline_rounded)),
  );
}
