import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/services/auth_service.dart';
import 'package:tabangnow_flutter/services/notification_center_service.dart';

class _TestAuth extends AuthService {
  @override
  Future<String?> getToken() async => 'test-token';
}

void main() {
  test('phone opts into independent ordinary audio without changing history', () async {
    final paths = <Uri>[];
    final service = NotificationCenterService(
      authService: _TestAuth(),
      client: MockClient((request) async {
        paths.add(request.url);
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(jsonEncode({'data': {}}), 200);
      }),
    );
    await service.pulse();
    await service.bell();
    expect(paths.first.path, '/api/v1/notifications/pulse');
    expect(paths.first.queryParameters, {'audio': '1', 'independent_read': '1'});
    expect(paths.last.queryParameters, {'history': '1'});
  });
}
