import 'dart:convert';
import 'dart:io';

// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/util/event_dates.dart';

void main() {
  test('compact : « 14/06 19h00 », année seulement si différente de l\'année courante', () {
    final now = DateTime(2026, 1, 1);
    expect(EventDates.compact(DateTime(2026, 6, 14, 19), now: now), '14/06 19h00');
    expect(EventDates.compact(DateTime(2027, 6, 14, 19), now: now), '14/06/2027 19h00');
    expect(EventDates.compact(DateTime(2026, 6, 4, 9, 5), now: now), '04/06 9h05');
  });

  // `.tr()` rend la clé en test (aucune locale chargée), donc `badge`/`short` ne sont pas
  // vérifiables littéralement ici : ce qui peut casser, c'est la copie des clés du client.
  test('les 3 blocs de dates copiés du client sont complets', () {
    final date = (jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map)['date'] as Map;
    expect((date['weekday'] as Map).length, 7);
    expect((date['weekday-short'] as Map).length, 7);
    expect((date['month-index'] as Map).length, 12);
    expect(date['weekday-short']['6'], 'Sam');
    expect(date['month-index']['6'], 'juin');
  });

  test('badge : le mois de plus de 4 lettres est abrégé (NOV.), les courts restent entiers', () {
    Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );
    expect(EventDates.badge(DateTime(2026, 11, 6)), ('6', 'NOV.'));
    expect(EventDates.badge(DateTime(2026, 7, 6)), ('6', 'JUIL.'));
    expect(EventDates.badge(DateTime(2026, 6, 21)), ('21', 'JUIN'));
    expect(EventDates.badge(DateTime(2026, 5, 1)), ('1', 'MAI'));
    expect(EventDates.badge(DateTime(2026, 8, 1)), ('1', 'AOÛT'));
    expect(EventDates.short(DateTime(2026, 11, 7, 19)), 'Sam. 7 novembre · 19h00', reason: 'short() garde le mois complet');
  });
}
