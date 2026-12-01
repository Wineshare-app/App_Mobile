import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// kosmos_chat n'embarque aucune chaîne : une clé absente s'affiche brute (« package.tchat.… »).
/// On relit les clés LITTÉRALES de ses sources (les clés construites par interpolation échappent
/// à la regex) et on exige leur présence dans fr-FR.json.
/// Racine des clés → nœud correspondant dans fr-FR.json, ou `null` si absente.
Object? _lookup(Map<String, dynamic> fr, String key) => key.split('.').fold<Object?>(fr, (node, part) => node is Map ? node[part] : null);

void main() {
  test('toutes les clés package.* et utils.* littérales du package sont traduites', () {
    final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, dynamic>;
    final pkg = (config['packages'] as List).cast<Map<String, dynamic>>().firstWhere((p) => p['name'] == 'kosmos_chat');
    final root = Directory.current.uri.resolve('.dart_tool/').resolve('${pkg['rootUri']}/');
    final lib = Directory.fromUri(root.resolve(pkg['packageUri'] as String));

    final re = RegExp(r'''["']((?:package\.[a-z]+|utils)\.[A-Za-z0-9_.\-]+)["']''');
    final keys = <String>{
      for (final f in lib.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        ...re.allMatches(f.readAsStringSync()).map((m) => m.group(1)!),
    };

    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    final missing = keys.where((k) => _lookup(fr, k) == null).toList()..sort();

    expect(keys, isNotEmpty);
    expect(missing, isEmpty);
  });

  test('clés construites par interpolation', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    final keys = [
      'package.tchat.message.today',
      'package.tchat.message.yesterday',
      'package.tchat.message.date',
      for (var i = 1; i <= 7; i++) 'date.day-by-id.$i',
      for (var i = 1; i <= 12; i++) 'date.month-by-id.$i',
    ];
    final missing = keys.where((k) => _lookup(fr, k) == null).toList()..sort();

    expect(missing, isEmpty);
  });

  test('pluriels des médias (reply-to et preview)', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    for (final key in ['package.tchat.reply-to.media', 'package.tchat.preview.media']) {
      final value = _lookup(fr, key);
      expect(value, isA<Map>(), reason: key);
      expect(value, containsPair('one', isNotNull), reason: key);
      expect(value, containsPair('other', isNotNull), reason: key);
    }
  });
}
