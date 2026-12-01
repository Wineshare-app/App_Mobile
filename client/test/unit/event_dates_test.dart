import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/event_dates.dart';

void main() {
  final date = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync())['date'];

  test('chaque mois de plus de 4 lettres a une forme courte de 5 caractères au plus', () {
    for (var m = 1; m <= 12; m++) {
      final full = date['month-index']['$m'] as String;
      final short = date['month-short']['$m'] as String;
      if (full.length > 4) expect(short.length, lessThanOrEqualTo(5), reason: full);
    }
    expect(date['month-short']['11'], 'nov.');
    expect(date['month-short']['6'], 'juin');
  });

  test('badge : les traductions ne sont pas montées, la clé « month-short » prouve la branche courte', () {
    // Sans EasyLocalization, tr() renvoie la clé : « date.month-index.11 » (> 4 caractères) → forme courte.
    expect(EventDates.badge(DateTime(2026, 11, 6)), ('6', 'DATE.MONTH-SHORT.11'));
  });
}
