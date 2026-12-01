import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/map_markers.dart';

void main() {
  group('épingles de la carte d’Explorer', () {
    test('couleur : vert pour un abonné (Premium), gris sinon', () {
      expect(pinColor(premium: true), WsColor.primaryFeed);
      expect(pinColor(premium: false), WsColor.postDescription);
    });

    test('empilement : abonnés au-dessus des non-abonnés, le sélectionné au-dessus de tous', () {
      final free = pinZIndex(premium: false, selected: false);
      final premium = pinZIndex(premium: true, selected: false);
      final selectedFree = pinZIndex(premium: false, selected: true);
      final selectedPremium = pinZIndex(premium: true, selected: true);
      expect(premium, greaterThan(free));
      expect(selectedFree, greaterThan(premium));
      expect(selectedPremium, selectedFree, reason: 'le sélectionné passe devant tout le monde, abonné ou non');
    });
  });
}
