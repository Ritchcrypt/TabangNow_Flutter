import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/services/auth_service.dart';
import 'package:tabangnow_flutter/services/distress_signal_service.dart';
import 'package:tabangnow_flutter/services/report_service.dart';

class _TestAuth extends AuthService {
  @override
  Future<String?> getToken() async => 'test-token';
}

void main() {
  test('dashboard card labels are complete', () {
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    expect(RegExp("label: 'Active Critical Incidents'").allMatches(home).length, 2);
    expect(RegExp("label: 'Resolved Incidents'").allMatches(home).length, 2);
  });
  test('live reports show actual name and incident-only severity', () {
    final report = File('lib/screens/reports_screen.dart').readAsStringSync();
    expect(report, contains("'name': 'Name'"));
    expect(report, isNot(contains("'details': 'Record / details'")));
    expect(report, contains("record['has_severity'] == true"));
    expect(report, contains("record['display_location']"));
  });
  test('SOS field search preserves resident scope, status and page', () async {
    final service = DistressSignalService(authService: _TestAuth(), client: MockClient((request) async {
      expect(request.url.path, '/api/v1/emergency-alerts/mine');
      expect(request.url.queryParameters, {'page':'2','q':'0917','search_field':'number','status':'acknowledged'});
      return http.Response('{"data":[],"meta":{"total":0}}', 200);
    }));
    expect((await service.index(page:2, query:'0917', searchField:'number', status:'acknowledged', residentView:true)).total, 0);
  });
  test('live report list and PDF use identical filters and selected IDs', () async {
    final service = ReportService(authService: _TestAuth(), client: MockClient((request) async {
      expect(request.url.queryParameters, {'period':'custom','categories[]':'feedback','search_field':'location','q':'Dao','date_from':'2026-12-01','date_to':'2026-12-05'});
      expect(request.headers['authorization'], 'Bearer test-token');
      if (request.method == 'POST') {
        expect(request.url.path, '/api/v1/reports/live/pdf');
        expect(jsonDecode(request.body), {'mode':'download_selected','selected':['feedback:5']});
        return http.Response('%PDF-test', 200, headers:{'content-type':'application/pdf'});
      }
      expect(request.url.path, '/api/v1/reports/live');
      return http.Response('{"data":{"records":[{"record_key":"feedback:5"}]}}', 200);
    }));
    final data = await service.liveIndex(period:'custom', category:'feedback', searchField:'location', query:' Dao ', dateFrom:'2026-12-01', dateTo:'2026-12-05');
    expect(data['data']['records'][0]['record_key'], 'feedback:5');
    final pdf = await service.livePdf(period:'custom', category:'feedback', searchField:'location', query:'Dao', dateFrom:'2026-12-01', dateTo:'2026-12-05', mode:'download_selected', selected:['feedback:5']);
    expect(utf8.decode(pdf.bytes), '%PDF-test');
  });
}
