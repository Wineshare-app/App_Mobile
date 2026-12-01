import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const labels = WsEstablishmentCardLabels(noneTitle: 'Aucun établissement détecté', noneSubtitle: "Sélectionner manuellement l'établissement", select: 'Sélectionner', change: 'Changer', detectedNearby: 'Détecté à proximité');
Widget host(Widget w) => ProviderScope(child: MaterialApp(home: Scaffold(body: w)));

void main() {
  testWidgets('aucun établissement : titre, sous-titre, lien Sélectionner, tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(WsEstablishmentCard(labels: labels, onTap: () => taps++)));
    expect(find.text('Aucun établissement détecté'), findsOneWidget);
    await tester.tap(find.text('Sélectionner'));
    expect(taps, 1);
  });
  testWidgets('détecté : nom, « Détecté à proximité · 40 m », lien Changer', (tester) async {
    await tester.pumpWidget(host(WsEstablishmentCard(labels: labels, establishment: const EstablishmentModel(id: 'e', name: 'Le Barav'), distanceMeters: 40, onTap: () {})));
    expect(find.text('Le Barav'), findsOneWidget);
    expect(find.text('Détecté à proximité · 40 m'), findsOneWidget);
    expect(find.text('Changer'), findsOneWidget);
  });
  testWidgets('choisi sans distance : pas de sous-titre de proximité', (tester) async {
    await tester.pumpWidget(host(WsEstablishmentCard(labels: labels, establishment: const EstablishmentModel(id: 'e', name: 'Le Barav', city: 'Paris 3e'), onTap: () {})));
    expect(find.textContaining('Détecté'), findsNothing);
    expect(find.text('Paris 3e'), findsOneWidget);
  });
}
