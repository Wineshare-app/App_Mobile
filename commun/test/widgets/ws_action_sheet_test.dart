import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  testWidgets('renvoie la valeur de l\'action, destructive en rouge', (tester) async {
    String? result;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () async => result = await showWsActionSheet<String>(context, title: 'Que souhaitez-vous faire ?', actions: const [
        WsSheetAction(label: 'Signaler', value: 'report'),
        WsSheetAction(label: 'Bloquer', value: 'block', destructive: true),
      ]),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Que souhaitez-vous faire ?'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Bloquer')).style!.color, WsColor.actionDestructive);
    await tester.tap(find.text('Bloquer'));
    await tester.pumpAndSettle();
    expect(result, 'block');
  });
}
