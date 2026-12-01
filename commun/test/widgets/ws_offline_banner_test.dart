import 'dart:async';
import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('bandeau visible hors-ligne, masqué en ligne', (tester) async {
    final ctrl = StreamController<bool>();
    await tester.pumpWidget(MaterialApp(home: WsOfflineBanner(isOffline: ctrl.stream, offlineLabel: 'Pas de connexion Internet', child: const Text('contenu'))));
    expect(find.text('Pas de connexion Internet'), findsNothing);
    ctrl.add(true);
    await tester.pump();
    expect(find.text('Pas de connexion Internet'), findsOneWidget);
    ctrl.add(false);
    await tester.pump();
    await tester.pump();
    expect(find.text('Pas de connexion Internet'), findsNothing);
    await ctrl.close();
  });

  testWidgets('état initial = premier évènement du stream injecté', (tester) async {
    await tester.pumpWidget(MaterialApp(home: WsOfflineBanner(isOffline: Stream.value(true), offlineLabel: 'Pas de connexion Internet', child: const Text('contenu'))));
    await tester.pump();
    expect(find.text('Pas de connexion Internet'), findsOneWidget);
    expect(find.text('contenu'), findsOneWidget);
  });

  testWidgets('onBackOnline : appelé une fois au retour du réseau, jamais au démarrage ni tant que la coupure dure', (tester) async {
    final ctrl = StreamController<bool>();
    var back = 0;
    await tester.pumpWidget(MaterialApp(home: WsOfflineBanner(isOffline: ctrl.stream, offlineLabel: 'Pas de connexion Internet', onBackOnline: () => back++, child: const Text('contenu'))));
    ctrl.add(false); // premier état : en ligne
    await tester.pump();
    expect(back, 0);
    ctrl.add(true);
    await tester.pump();
    ctrl.add(true);
    await tester.pump();
    expect(back, 0);
    ctrl.add(false);
    await tester.pump();
    expect(back, 1);
    ctrl.add(false);
    await tester.pump();
    expect(back, 1);
    await ctrl.close();
  });
}
