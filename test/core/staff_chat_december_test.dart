import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabangnow_flutter/services/staff_chat_service.dart';

void main() {
  test('message retry IDs are UUID v4 and unique', () {
    final ids = List.generate(100, (_) => StaffChatService.newToken());
    final pattern = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    expect(ids.every(pattern.hasMatch), isTrue);
    expect(ids.toSet().length, ids.length);
  });
  test('staff chat header is restricted to staff and shares authenticated API', () {
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    final service = File('lib/services/staff_chat_service.dart').readAsStringSync();
    final screen = File('lib/screens/staff_chat_screen.dart').readAsStringSync();
    expect(
      home,
      matches(RegExp(r"if \(_role == 'admin' \|\| _role == 'official' \|\| _role == 'dao' \|\| _role == 'deru'\)\s*\.\.\.\[\s*StaffChatButton\(")),
    );
    expect(RegExp(r'\bStaffChatButton\(').allMatches(home).length, 1);
    expect(home, contains("StaffChatButton(key: ValueKey(widget.user['id']), authService: _authService)"));
    expect(service, contains('/api/v1/staff-chat/'));
    expect(service, contains('client_token'));
    expect(service, contains('first_id'));
    expect(screen, contains('hidden_through_id'));
    expect(screen, contains('AppLifecycleState.resumed'));
    expect(screen, contains('Load older messages'));
    expect(screen, contains('Clear conversation?'));
  });
}
