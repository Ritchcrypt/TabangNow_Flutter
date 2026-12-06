import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/services/auth_service.dart';
import 'package:tabangnow_flutter/services/distress_signal_service.dart';

class _TestAuth extends AuthService {
  @override
  Future<String?> getToken() async => 'test-token';
}

void main() {
  test('live location uses separate reporter write and authenticated read', () async {
    final service = DistressSignalService(authService: _TestAuth(), client: MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer pinned-token');
      if (request.method == 'POST') {
        expect(request.url.path, '/api/v1/emergency-alerts/42/live-location/reporter');
        expect(jsonDecode(request.body)['action'], 'stop');
      } else {
        expect(request.url.path, '/api/v1/emergency-alerts/42/live-location');
      }
      return http.Response('{"state":"not_sharing"}', 200);
    }));
    expect((await service.liveLocation(42, 'pinned-token'))['state'], 'not_sharing');
    expect((await service.updateLiveLocation(42, 'pinned-token', residentView: true,
      data: {'action':'stop','session':'test'}))['state'], 'not_sharing');
  });
  test('resident reads use separate ownership scoped endpoints', () async {
    final paths = <String>[];
    final service = DistressSignalService(authService: _TestAuth(), client: MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(request.url.path.endsWith('/42') ? '{"data":{"id":42}}' : '{"data":[{"id":42}]}', 200);
    }));
    expect((await service.index(residentView: true)).alerts.single['id'], 42);
    expect((await service.show(42, residentView: true))['id'], 42);
    expect(paths, ['/api/v1/emergency-alerts/mine', '/api/v1/emergency-alerts/mine/42']);
  });

  test('directory changes send authenticated JSON', () async {
    final service = DistressSignalService(authService: _TestAuth(), client: MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/emergency/types/manage');
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {'type_action':'add','type_label':'Water rescue'});
      return http.Response('{"data":{"custom-key":"Water rescue"}}', 200);
    }));
    expect(await service.manageEmergencyType(action: 'add', value: 'Water rescue'), {'custom-key':'Water rescue'});
  });
  test('search and status reach the server with pagination', () async {
    final service = DistressSignalService(authService: _TestAuth(), client: MockClient((request) async {
      expect(request.url.queryParameters, {'page': '2', 'q': 'Ana %', 'status': 'active'});
      expect(request.headers['authorization'], 'Bearer test-token');
      return http.Response(jsonEncode({'data': [{'id': 42}], 'meta': {'current_page': 2, 'last_page': 3, 'total': 45}}), 200);
    }));
    final result = await service.index(page: 2, query: ' Ana % ', status: 'active');
    expect(result.currentPage, 2);
    expect(result.lastPage, 3);
    expect(result.total, 45);
    expect(result.alerts.single['id'], 42);
  });

  test('short identifier does not alter stored identifier', () {
    final alert = <String, dynamic>{'id': 42, 'alert_code': 'SOS-20261205-000042'};
    expect(distressDisplayCode(alert), 'SOS-42');
    expect(alert['alert_code'], 'SOS-20261205-000042');
  });

  test('explicit unknown reported time does not use inconsistent trigger time', () {
    expect(distressReportedTime({'reported_at': null, 'triggered_at': '2026-12-05T10:00:00Z'}), 'Unknown');
    expect(distressReportedTime({'triggered_at': 'invalid'}), 'Unknown');
  });
}
