import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  for (final (label, expected) in [('Créer un compte', WsLoginWallChoice.createAccount), ('Se connecter', WsLoginWallChoice.login), ('Plus tard', WsLoginWallChoice.later)]) {
    testWidgets('$label → $expected', (tester) async {
      WsLoginWallChoice? choice;
      await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () async => choice = await showWsLoginWall(context, title: 'Connectez-vous', message: 'm', createLabel: 'Créer un compte', loginLabel: 'Se connecter', laterLabel: 'Plus tard'),
        child: const Text('open')))))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(choice, expected);
    });
  }
}
