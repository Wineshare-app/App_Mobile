import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/util/opening_hours.dart';

/// Le jeu exact de p-094 : lun/mar/mer 18:00–00:00, jeu/ven 18:00–02:00, sam 16:00–02:00,
/// dim fermé. `close: 1440` = minuit, jamais 0.
Map<String, dynamic> _p094() => {
      'mon': {'closed': false, 'open': 1080, 'close': 1440},
      'tue': {'closed': false, 'open': 1080, 'close': 1440},
      'wed': {'closed': false, 'open': 1080, 'close': 1440},
      'thu': {'closed': false, 'open': 1080, 'close': 1560},
      'fri': {'closed': false, 'open': 1080, 'close': 1560},
      'sat': {'closed': false, 'open': 960, 'close': 1560},
      'sun': {'closed': true},
    };

/// Semaine du 21 septembre 2026 : lundi 21 → dimanche 27.
DateTime _mon(int h, int m) => DateTime(2026, 9, 21, h, m);
DateTime _tue(int h, int m) => DateTime(2026, 9, 22, h, m);
DateTime _thu(int h, int m) => DateTime(2026, 9, 24, h, m);
DateTime _fri(int h, int m) => DateTime(2026, 9, 25, h, m);
DateTime _sun(int h, int m) => DateTime(2026, 9, 27, h, m);

void main() {
  test('1. close == 00:00 est normalisé à 1440, et l\'intervalle est [open, close)', () {
    // Un document qui aurait stocké minuit en 0 : la normalisation le remonte à 1440.
    expect(OpeningHours.normalize({'mon': {'open': 1080, 'close': 0}})['mon'], {'closed': false, 'open': 1080, 'close': 1440});

    expect(OpeningHours.isOpenAt(_p094(), now: _mon(23, 59)), isTrue);
    expect(OpeningHours.isOpenAt(_p094(), now: _tue(0, 0)), isFalse, reason: 'close est exclusif');
  });

  test('2. le début est inclusif', () {
    expect(OpeningHours.isOpenAt(_p094(), now: _mon(18, 0)), isTrue);
    expect(OpeningHours.isOpenAt(_p094(), now: _mon(17, 59)), isFalse);
  });

  test('3. close == 02:00 : ouvert jusqu\'à 01:59, fermé à 02:00', () {
    expect(OpeningHours.isOpenAt(_p094(), now: _fri(1, 0)), isTrue);
    expect(OpeningHours.isOpenAt(_p094(), now: _fri(1, 59)), isTrue);
    expect(OpeningHours.isOpenAt(_p094(), now: _fri(2, 0)), isFalse);
  });

  test('4. pas de débordement fantôme : fermé jeudi 01:00, mercredi ferme à 00:00', () {
    expect(OpeningHours.isOpenAt(_p094(), now: _thu(1, 0)), isFalse);
  });

  test('5. un jour fermé est fermé, et formatRange rend le libellé « Fermé »', () {
    expect(OpeningHours.isOpenAt(_p094(), now: _sun(20, 0)), isFalse);
    expect(OpeningHours.formatRange(_p094()['sun'], closedLabel: 'Fermé'), 'Fermé');
    // Un jour absent ou illisible se lit comme fermé, jamais en levant.
    expect(OpeningHours.formatRange(null, closedLabel: 'Fermé'), 'Fermé');
    expect(OpeningHours.formatRange({'open': '18:00', 'close': '02:00'}, closedLabel: 'Fermé'), 'Fermé');
  });

  test('6. ouvert dimanche 01:00 alors que dimanche est marqué fermé — samedi déborde', () {
    expect(OpeningHours.isOpenAt(_p094(), now: _sun(1, 0)), isTrue);
    expect(OpeningHours.openUntilLabel(_p094(), now: _sun(1, 0)), '2h');
  });

  test('7. bouclage de semaine : un dimanche 20:00→02:00 ouvre le lundi 01:00', () {
    final h = _p094()..['sun'] = {'closed': false, 'open': 1200, 'close': 1560};
    expect(OpeningHours.isOpenAt(h, now: _mon(1, 0)), isTrue, reason: 'index 7 → 1');
  });

  test('8. aller-retour JSON : close 1440 survit et ne redevient pas 0', () {
    final round = jsonDecode(jsonEncode(OpeningHours.normalize(_p094()))) as Map<String, dynamic>;
    expect(round['mon'], {'closed': false, 'open': 1080, 'close': 1440});
    expect(OpeningHours.isOpenAt(round, now: _mon(23, 59)), isTrue);
  });

  test('9. document sans openingHours : openUntilLabel rend null, aucun crash', () {
    expect(OpeningHours.openUntilLabel(null, now: _mon(20, 0)), isNull);
    expect(OpeningHours.openUntilLabel(const {}, now: _mon(20, 0)), isNull);
    expect(OpeningHours.isOpenAt(const {}, now: _mon(20, 0)), isFalse);
    // Valeurs inattendues : même traitement, aucune exception.
    expect(OpeningHours.openUntilLabel({'mon': 'ouvert le soir'}, now: _mon(20, 0)), isNull);
  });

  test('10. format du libellé : « 22h », « 22h30 », « 2h »', () {
    final h = <String, dynamic>{
      'mon': {'closed': false, 'open': 1080, 'close': 1320},
      'tue': {'closed': false, 'open': 1080, 'close': 1350},
    };
    expect(OpeningHours.openUntilLabel(h, now: _mon(20, 0)), '22h');
    expect(OpeningHours.openUntilLabel(h, now: _tue(20, 0)), '22h30');
    expect(OpeningHours.openUntilLabel(_p094(), now: _fri(1, 0)), '2h');
  });

  test('11. la normalisation est idempotente', () {
    final once = OpeningHours.normalize(_p094());
    expect(OpeningHours.normalize(once), once);
    // Y compris sur une entrée dégradée (minuit à 0, jour absent, valeur illisible).
    final messy = OpeningHours.normalize({'mon': {'open': 1080, 'close': 0}, 'wed': 'fermé'});
    expect(OpeningHours.normalize(messy), messy);
  });

  test('l\'affichage d\'une plage suit p-094', () {
    expect(OpeningHours.formatRange(_p094()['mon'], closedLabel: 'Fermé'), '18:00 – 00:00');
    expect(OpeningHours.formatRange(_p094()['sat'], closedLabel: 'Fermé'), '16:00 – 02:00');
  });

  test('closeAllowed : une fermeture avant l\'ouverture n\'est admise que jusqu\'à 06:00 (lendemain)', () {
    expect(OpeningHours.closeAllowed(open: 1080, close: 1260), isTrue, reason: '18:00 – 21:00');
    expect(OpeningHours.closeAllowed(open: 1080, close: 0), isTrue, reason: '18:00 – 00:00');
    expect(OpeningHours.closeAllowed(open: 1080, close: 120), isTrue, reason: '18:00 – 02:00');
    expect(OpeningHours.closeAllowed(open: 1080, close: 360), isTrue, reason: '06:00 pile');
    expect(OpeningHours.closeAllowed(open: 1080, close: 361), isFalse, reason: '18:00 – 06:01');
    expect(OpeningHours.closeAllowed(open: 600, close: 480), isFalse, reason: '10:00 – 08:00 (ticket)');
    expect(OpeningHours.closeAllowed(open: 600, close: 600), isFalse, reason: 'mêmes heures');
  });
}
