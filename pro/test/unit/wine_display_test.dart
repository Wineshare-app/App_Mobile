import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/util/wine_display.dart';

void main() {
  test('drapeau : émoji depuis le code ISO, rien pour Autre', () {
    expect(flagOf('FR'), '🇫🇷');
    expect(flagOf('it'), '🇮🇹');
    expect(flagOf(''), '');
    expect(flagOf('XYZ'), '');
  });

  test('région : composée avec le pays, décomposée à la relecture', () {
    expect(composeRegion('Bordeaux', 'FR'), 'Bordeaux, France');
    expect(composeRegion('  Toscane ', 'IT'), 'Toscane, Italie');
    expect(composeRegion('Mendoza', ''), 'Mendoza');
    expect(composeRegion('', 'FR'), '');
    expect(splitRegion('Bordeaux, France', 'FR'), 'Bordeaux');
    expect(splitRegion('Bordeaux, France', 'IT'), 'Bordeaux, France');
    expect(splitRegion('Mendoza', ''), 'Mendoza');
  });

  test('ligne d\'origine : drapeau, région, appellation', () {
    const e = WineEntry(id: 'e', wineId: 'w', name: 'Margaux', region: 'Bordeaux, France', appellation: 'Margaux AOC', country: 'FR', rank: 0);
    expect(originLine(e), '🇫🇷 Bordeaux, France • Margaux AOC');
    expect(originLine(const WineEntry(id: 'e', wineId: 'w', name: 'x', region: 'Mendoza', rank: 0)), 'Mendoza');
  });

  test('prix : entier sans décimale, sinon virgule', () {
    expect(formatPrice(12), '12 €');
    expect(formatPrice(9.5), '9,50 €');
  });

  test('moveItem suit la convention de ReorderableListView (newIndex décalé vers le bas)', () {
    expect(moveItem(['a', 'b', 'c', 'd'], 0, 3), ['b', 'c', 'a', 'd']); // a lâché avant d
    expect(moveItem(['a', 'b', 'c', 'd'], 3, 0), ['d', 'a', 'b', 'c']);
    expect(moveItem(['a', 'b', 'c'], 1, 1), ['a', 'b', 'c']);
    expect(moveItem(['a', 'b', 'c'], 1, 2), ['a', 'b', 'c']); // lâché sur place
  });

  test('grisage au-delà de la limite gratuite', () {
    expect(isHiddenAt(4), isFalse);
    expect(isHiddenAt(5), isTrue);
  });

  test('compte Premium : plus aucun vin grisé', () {
    expect(isHiddenAt(5, premium: true), isFalse);
    expect(isHiddenAt(40, premium: true), isFalse);
  });

  test('WineEntry : lecture tolérante et vue WineModel pour commun', () {
    final e = WineEntry.fromMap('e1', {'wineId': 'w1', 'name': 'Margaux', 'region': 'Bordeaux, France', 'glassPrice': 12, 'bottlePrice': null, 'rank': 2, 'image': ''});
    expect(e.glassPrice, 12);
    expect(e.bottlePrice, isNull);
    expect(e.image, isNull);
    expect(e.rank, 2);
    final w = e.toWineModel('le-barav');
    expect(w.id, 'w1');
    expect(w.origin, 'Bordeaux, France');
    expect(w.establishmentIds, ['le-barav']);
    expect(WineEntry.fromMap('e2', {'name': 'x'}).rank, 0);
  });
}
