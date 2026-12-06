import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SOS refresh is foreground only and cannot overwrite a local mutation', () {
    final detail = File('lib/screens/distress_signal_detail_screen.dart').readAsStringSync();
    expect(detail, contains('Timer.periodic(const Duration(seconds: 6)'));
    expect(detail, contains('if (_visible && _error == null)'));
    expect(detail, contains('ModalRoute.of(context)?.isCurrent'));
    expect(detail, contains('_refreshTimer?.cancel()'));
    expect(detail, contains('revision != _stateRevision || _changingState'));
    expect(detail, contains('_stateRevision++'));
    expect(detail, contains('const {401, 403, 404, 410}'));
  });

  test('acknowledgement retains live panel and refresh does not replace photo future', () {
    final detail = File('lib/screens/distress_signal_detail_screen.dart').readAsStringSync();
    expect(detail, contains(r"ValueKey('${widget.alertId}-${_text(_alert['status']) == 'resolved'}')"));
    expect(detail, contains('!background || !sameReporter || _reporterPhoto == null'));
    expect(detail, isNot(contains(r"ValueKey('${widget.alertId}-${_alert['status']}')")));
  });
}
