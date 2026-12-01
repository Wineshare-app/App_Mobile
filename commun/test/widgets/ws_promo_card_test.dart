import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 333, child: child))));

void main() {
  testWidgets('titre, validité et pastille', (tester) async {
    await tester.pumpWidget(host(const WsPromoCard(title: '-30% sur les vins nature', validityLabel: 'Valable jusqu\'au 30 juin', badge: '-30%')));
    expect(find.text('-30% sur les vins nature'), findsOneWidget);
    expect(find.text('Valable jusqu\'au 30 juin'), findsOneWidget);
    expect(find.text('-30%'), findsOneWidget);
  });

  testWidgets('pastille et validité vides : masquées', (tester) async {
    await tester.pumpWidget(host(const WsPromoCard(title: 'Créez un compte', validityLabel: '')));
    expect(find.text('Créez un compte'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('onTap appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsPromoCard(title: 'Créez un compte', validityLabel: '', onTap: () => called = true)));
    await tester.tap(find.text('Créez un compte'));
    expect(called, true);
  });
}
