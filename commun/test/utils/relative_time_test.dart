import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 9, 15, 12, 0);
  test('moins d\'une minute → À l\'instant', () => expect(relativeTimeFr(now.subtract(const Duration(seconds: 30)), now: now), "À l'instant"));
  test('20 minutes', () => expect(relativeTimeFr(now.subtract(const Duration(minutes: 20)), now: now), 'Il y a 20 min'));
  test('2 heures', () => expect(relativeTimeFr(now.subtract(const Duration(hours: 2, minutes: 10)), now: now), 'Il y a 2h'));
  test('3 jours', () => expect(relativeTimeFr(now.subtract(const Duration(days: 3)), now: now), 'Il y a 3j'));
  test('plus de 7 jours → date courte', () => expect(relativeTimeFr(DateTime(2026, 8, 1), now: now), '01/08/2026'));
}
