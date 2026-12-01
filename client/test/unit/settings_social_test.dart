import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// R06 : TikTok remplace X dans la section Réseaux sociaux des Paramètres (monter l'écran exige Firebase).
void main() {
  final settings = (jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map)['app']['settings'] as Map;

  test('libellé TikTok présent, libellé X retiré', () {
    expect(settings['tiktok'], 'TikTok');
    expect(settings.containsKey('x'), isFalse);
  });

  test('la cellule TikTok est branchée sur tiktokUrl, plus de cellule X', () {
    final src = File('lib/config/settings.config.dart').readAsStringSync();
    expect(src, contains('tag: "social-tiktok"'));
    expect(src, contains('meta?.tiktokUrl'));
    expect(src, isNot(contains('social-x')));
  });
}
