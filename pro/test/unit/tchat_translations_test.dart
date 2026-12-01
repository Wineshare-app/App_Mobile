import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Chemin en pointillés (`a.b.c`) résolu dans l'arbre JSON des traductions, ou null si absent.
Object? lookup(Map<String, dynamic> fr, String key) => key.split('.').fold<Object?>(fr, (node, part) => node is Map ? node[part] : null);

/// kosmos_chat n'embarque aucune chaîne : une clé absente s'affiche brute (« package.tchat.… »).
/// Le package utilise aussi des clés `package.picker.*` et le bloc `utils.*` de l'app hôte (revue
/// finale, M1) — la regex couvre donc `package.<n'importe quoi>.*` et `utils.*`. On relit les clés
/// LITTÉRALES de ses sources (les clés construites par interpolation échappent à la regex) et on
/// exige leur présence dans fr-FR.json.
void main() {
  test('toutes les clés package.*.* et utils.* littérales du package sont traduites', () {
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
    final missing = keys.where((k) => lookup(fr, k) == null).toList()..sort();

    expect(keys, isNotEmpty);
    expect(missing, isEmpty);
  });

  /// Séparateur de date de la conversation (`message_view.dart:933,1199`) : la clé du jour est
  /// construite par interpolation (`"package.tchat.message.${isToday ? "today" : … }"`), invisible
  /// à la regex ci-dessus ; son texte insère `weekday`/`day`/`month` via `date.day-by-id.$weekday`
  /// et `date.month-by-id.$month` (`warning_box.dart`, `.tr(namedArgs: …)`).
  test('clés construites par interpolation (séparateur de date, message_view.dart:933)', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    final keys = [
      'package.tchat.message.today',
      'package.tchat.message.yesterday',
      'package.tchat.message.date',
      for (var i = 1; i <= 7; i++) 'date.day-by-id.$i',
      for (var i = 1; i <= 12; i++) 'date.month-by-id.$i',
    ];
    for (final k in keys) {
      expect(lookup(fr, k), isNotNull, reason: k);
    }
  });

  /// `reply-to.media` et `preview.media` ne sont lus qu'avec `.plural(count)` (`message_builder.dart:619,747`,
  /// jamais `.tr()`) : une chaîne simple affiche « …media.other » sur un message à plusieurs médias.
  test('reply-to.media et preview.media sont des pluriels (one/other), pas des chaînes simples', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    for (final k in ['package.tchat.reply-to.media', 'package.tchat.preview.media']) {
      final value = lookup(fr, k);
      expect(value, isA<Map>(), reason: k);
      expect((value as Map)['one'], isNotNull, reason: k);
      expect(value['other'], isNotNull, reason: k);
    }
  });
}
