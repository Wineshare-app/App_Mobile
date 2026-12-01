import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 9, 15);
  test('18 ans jour pour jour → ok', () => expect(isAtLeast18(DateTime(2008, 9, 15), now: now), isTrue));
  test('17 ans et 364 jours → refusé', () => expect(isAtLeast18(DateTime(2008, 9, 16), now: now), isFalse));
  test('29 février → ok au 1er mars', () => expect(isAtLeast18(DateTime(2008, 2, 29), now: DateTime(2026, 3, 1)), isTrue));
  test('futur → refusé', () => expect(isAtLeast18(DateTime(2030, 1, 1), now: now), isFalse));
}
