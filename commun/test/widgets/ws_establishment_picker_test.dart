import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const items = [EstablishmentModel(id: 'b', name: 'Le Barav', city: 'Paris 3e'), EstablishmentModel(id: 'c', name: "La Cave d'Or", city: 'Paris 11e')];

void main() {
  testWidgets('recherche puis sélection renvoie le modèle', (tester) async {
    EstablishmentModel? picked;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () async => picked = await showWsEstablishmentPicker(context, items: items, title: 'Établissement', searchHint: 'Rechercher…', emptyLabel: 'Aucun résultat'),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Le Barav'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'cave');
    await tester.pumpAndSettle();
    expect(find.text('Le Barav'), findsNothing);
    await tester.tap(find.text("La Cave d'Or"));
    await tester.pumpAndSettle();
    expect(picked!.id, 'c');
  });
}
