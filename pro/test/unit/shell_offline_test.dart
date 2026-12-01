import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Le shell pose `WsOfflineBanner(offlineLabel: 'app.offline'.tr())` : une clé absente afficherait
/// « app.offline » en brut dans le bandeau rouge.
void main() {
  test('app.offline est traduite (libellé du bandeau hors-ligne du shell)', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    final label = (fr['app'] as Map<String, dynamic>)['offline'];
    expect(label, isA<String>());
    expect((label as String).trim(), isNotEmpty);
  });
}
