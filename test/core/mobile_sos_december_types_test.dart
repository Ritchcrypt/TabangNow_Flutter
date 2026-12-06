import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/services/auth_service.dart';
import 'package:tabangnow_flutter/services/mobile_sos_service.dart';

void main() {
  test('public emergency type directory uses shared API', () async {
    final service = MobileSosService(
      authService: AuthService(),
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/emergency/types');
        expect(request.headers.containsKey('authorization'), isFalse);
        return http.Response(jsonEncode({'data': {'custom-test': 'Rescue'}}), 200);
      }),
    );
    expect(await service.emergencyTypes(), {'custom-test': 'Rescue'});
  });

  test('directory failure is explicit and can be handled by the SOS form', () async {
    final service = MobileSosService(
      authService: AuthService(),
      client: MockClient((_) async => http.Response('{"message":"Unavailable"}', 503)),
    );
    await expectLater(service.emergencyTypes(), throwsA(isA<MobileSosException>()));
  });
}
