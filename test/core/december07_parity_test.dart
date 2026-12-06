import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/core/incident_presentation.dart';
import 'package:tabangnow_flutter/services/auth_service.dart';
import 'package:tabangnow_flutter/services/distress_signal_service.dart';

class _Auth extends AuthService {
  @override
  Future<String?> getToken() async => 'fixture-token';
}
void main() {
  test('response official follows current website display rules', () {
    expect(incidentResponseOfficial({'assigned_tanod': {'name': 'Official A'}, 'assigned_to': 42}), 'Official A');
    expect(incidentResponseOfficial({'assigned_to': 42}), 'Official #42');
    expect(incidentResponseOfficial({}), 'Unassigned');
  });
  test('SOS reporter photo uses authenticated record scoped API', () async {
    final service = DistressSignalService(authService: _Auth(), client: MockClient((request) async {
      expect(request.url.path, '/api/v1/emergency-alerts/42/reporter-photo');
      expect(request.headers['authorization'], 'Bearer fixture-token');
      return http.Response.bytes([1, 2, 3], 200, headers: {'content-type': 'image/png'});
    }));
    expect(await service.reporterPhoto(42), [1, 2, 3]);
  });
  test('missing or invalid photo falls back to default avatar', () async {
    for (final response in [http.Response('', 404), http.Response('not image', 200, headers: {'content-type':'application/json'})]) {
      final service = DistressSignalService(authService: _Auth(), client: MockClient((_) async => response));
      expect(await service.reporterPhoto(42), isNull);
    }
  });
  test('dashboard deep link, response summary and short ID are wired', () {
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    expect(home, contains('onOpenIncident: _openRecentIncident'));
    expect(home, contains('incidentId: id, user: widget.user'));
    final detail = File('lib/screens/incident_detail_screen.dart').readAsStringSync();
    expect(detail, contains('incidentResponseOfficial(incident)'));
    expect(File('lib/screens/incidents_screen.dart').readAsStringSync(), contains(r'INC-$id'));
  });
  test('live location survives missing recorded pin and bell refreshes remote reads', () {
    final detail = File('lib/screens/distress_signal_detail_screen.dart').readAsStringSync();
    expect(detail, contains("resolved: _text(_alert['status']) == 'resolved', point: point"));
    final live = File('lib/widgets/distress_live_location_panel.dart').readAsStringSync();
    expect(live, contains('final LatLng? point;'));
    expect(live, contains('recorded ?? firstLive'));
    final bell = File('lib/widgets/global_notification_bell.dart').readAsStringSync();
    expect(bell, contains('_pollInterval = Duration(seconds: 3)'));
    expect(bell, contains('++_idlePolls >= 2'));
    expect(bell, isNot(contains('++_idlePolls >= 5')));
    expect(bell, contains('revision != _bellRequestRevision'));
  });
}
