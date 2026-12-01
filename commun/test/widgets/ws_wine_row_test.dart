import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 333, child: child))));

void main() {
  testWidgets('nom, origine « région · appellation » et prix', (tester) async {
    await tester.pumpWidget(host(const WsWineRow(
      wine: WineModel(id: 'm', name: 'Château Margaux 2018', region: 'Bordeaux, France', appellation: 'Margaux AOC'),
      price: '12 €',
      priceUnit: '/ la bouteille',
    )));
    expect(find.text('Château Margaux 2018'), findsOneWidget);
    expect(find.text('Bordeaux, France · Margaux AOC'), findsOneWidget);
    expect(find.text('12 €'), findsOneWidget);
    expect(find.text('/ la bouteille'), findsOneWidget);
  });

  testWidgets('sans origine ni prix, la ligne ne rend que le nom', (tester) async {
    await tester.pumpWidget(host(const WsWineRow(wine: WineModel(id: 'x', name: 'Vin inconnu'))));
    expect(find.text('Vin inconnu'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('onTap appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsWineRow(wine: const WineModel(id: 'x', name: 'Vin'), onTap: () => called = true)));
    await tester.tap(find.text('Vin'));
    expect(called, true);
  });
}
