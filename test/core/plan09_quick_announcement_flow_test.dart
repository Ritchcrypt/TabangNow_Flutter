import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/screens/announcement_create_screen.dart';
import 'package:tabangnow_flutter/services/announcement_service.dart';
import 'package:tabangnow_flutter/services/auth_service.dart';

class _FixtureAuth extends AuthService {
  @override
  Future<String?> getToken() async => 'fixture-token';
}

void main() {
  test('quick template management transports icon and visibility metadata', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/announcements/presets');
      expect(request.headers['authorization'], 'Bearer fixture-token');
      expect(jsonDecode(request.body), {
        'preset_action': 'save',
        'preset_title': 'Power Outage',
        'preset_content': 'Follow official updates.',
        'quick_enabled': true,
        'quick_icon': 'bolt',
      });
      return http.Response(jsonEncode({'data': [{'value':'custom-power',
        'title':'Power Outage','quick_enabled':true,'quick_icon':'bolt'}]}), 200);
    });
    addTearDown(client.close);
    final service = AnnouncementService(authService: _FixtureAuth(), client: client);
    final options = await service.managePresets(action:'save', title:'Power Outage',
      content:'Follow official updates.', quickEnabled:true, quickIcon:'bolt');
    expect(options.single['quick_icon'], 'bolt');
    expect(options.single['quick_enabled'], isTrue);
  });

  for (final combined in [false, true]) {
    testWidgets(combined ? 'combined selection sends exactly one targeted request'
        : 'one-tap emergency requires targets and sends once', (tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/announcements');
        expect(request.headers['authorization'], 'Bearer fixture-token');
        expect(request.headers['x-tabangnow-workflow'], 'announcement-v1');
        requests.add(Map<String, dynamic>.from(jsonDecode(request.body) as Map));
        return http.Response('{"message":"Fixture only"}', 201);
      });
      addTearDown(client.close);
      final service = AnnouncementService(authService: _FixtureAuth(), client: client);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) {
        return TextButton(onPressed: () {
          Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) =>
            AnnouncementCreateScreen(service:service, categories:const [], priorities:const [],
              audiences:const [{'value':'residents','label':'Residents Only'}, {'value':'deru','label':'DERU Only'}],
              barangays:const [{'id':11,'name':'Agtambi'}, {'id':22,'name':'Duyoc'}],
              presets:const [{'value':'custom-power','title':'Power Outage','content':'Follow official updates.',
                'quick_enabled':true,'quick_icon':'bolt'}], canManagePresets:true, canAttachPhoto:false)));
        }, child: const Text('Open fixture'));
      }))));
      await tester.tap(find.text('Open fixture'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Initial quick composer layout');
      final fire = find.byKey(const ValueKey('quick-card-quick-fire'));
      expect(tester.widget<OutlinedButton>(fire).onPressed, isNull);
      expect(requests, isEmpty);
      expect(find.text('Power Outage'), findsOneWidget);
      if (combined) {
        await tester.tap(find.byKey(const ValueKey('quick-checkbox-quick-fire')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('quick-checkbox-quick-flood')));
        await tester.pumpAndSettle();
        expect(requests, isEmpty);
        expect(tester.takeException(), isNull, reason: 'Combined checkbox selection layout');
        await tester.ensureVisible(find.text('Custom'));
        await tester.tap(find.text('Custom'));
        await tester.pumpAndSettle();
        expect(find.text('Custom Announcement'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Custom composer layout');
        await tester.ensureVisible(find.text('Quick'));
        await tester.tap(find.text('Quick'));
        await tester.pumpAndSettle();
        expect(find.text('Send selected (2)'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Restored quick composer layout');
      }
      await tester.ensureVisible(find.text('Select All'));
      await tester.tap(find.text('Select All'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Barangay selection layout');
      if (combined) {
        await tester.ensureVisible(find.text('Residents Only'));
        await tester.tap(find.text('Residents Only'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('DERU Only').last);
        await tester.pumpAndSettle();
        final send = find.text('Send selected (2)');
        await tester.ensureVisible(send);
        await tester.tap(send);
      } else {
        await tester.ensureVisible(fire);
        await tester.tap(fire);
      }
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      final payload = requests.single;
      expect(payload['announcement_preset_key'], 'quick-combined');
      expect(payload['quick_announcement_keys'], combined ? ['quick-fire','quick-flood'] : ['quick-fire']);
      expect(payload['barangay_ids'], [11,22]);
      expect(payload['audience'], combined ? 'deru' : 'residents');
      expect(payload['priority'], 'emergency');
      expect(payload['resident_emergency_broadcast'], isFalse);
      expect(payload['activate_calamity_mode'], isFalse);
      expect(find.text('Open fixture'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
