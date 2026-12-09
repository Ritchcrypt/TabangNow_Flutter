import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabangnow_flutter/services/registration_service.dart';

void main() {
  test('resident registration sends the Capstone 18 age contract', () {
    final service = File(
      'lib/services/registration_service.dart',
    ).readAsStringSync();
    final screen = File(
      'lib/screens/register_screen.dart',
    ).readAsStringSync();

    expect(service, contains("'date_of_birth': dateOfBirth.trim()"));
    expect(service, isNot(contains('age_confirmation')));
    expect(screen, contains('Date of birth (18+)'));
    expect(screen, contains('SearchableBarangayPicker'));
    expect(screen, contains('Admin approval is required before login.'));
    expect(screen, contains('_dateOfBirthController'));
    expect(screen, isNot(contains('_ageConfirmed')));
    expect(screen, isNot(contains('CheckboxListTile(')));
    expect(screen, contains('_earliestEligibleBirthDate'));
    expect(screen, contains('_latestEligibleBirthDate'));
  });

  test('registration sends birth date without a fabricated age flag', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/auth/register');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['date_of_birth'], '2000-01-01');
      expect(body['barangay_id'], 1);
      expect(body.containsKey('age_confirmation'), isFalse);
      return http.Response('{"approval_required":true}', 201);
    });
    addTearDown(client.close);
    final service = RegistrationService(client: client);
    final result = await service.registerResident(
      name: 'Resident',
      email: 'resident@example.com',
      contactNumber: '09123456789',
      address: 'Dao, Capiz',
      dateOfBirth: '2000-01-01',
      barangayId: 1,
      password: 'TestPassword123!',
      passwordConfirmation: 'TestPassword123!',
    );
    expect(result['approval_required'], isTrue);
  });

  test('only Admin incident reports can authoritatively set severity', () {
    final source = File(
      'lib/screens/report_incident_screen.dart',
    ).readAsStringSync();

    expect(source, contains('bool get _canAssessSeverity'));
    expect(source, contains("_role == 'admin';"));
    expect(source, isNot(contains("_role == 'admin' || _role == 'official'")));
    expect(source, contains('Pending assessment by Admin.'));
    expect(source, contains('Severity assessment'));
    expect(
      source,
      contains("priority: _canAssessSeverity ? (_priority ?? '') : 'low'"),
    );
  });
}
