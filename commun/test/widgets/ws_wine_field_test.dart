import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const margaux = WineModel(id: 'm', name: 'Château Margaux Millésime 2018');

void main() {
  testWidgets('saisie → suggestions → tap remplit le champ et remonte le vin', (tester) async {
    final controller = TextEditingController();
    WineModel? picked;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: WsWineField(
      controller: controller, hint: 'Château Margaux 2018...', suggestionsOf: (p) => p.isEmpty ? [] : [margaux], onPicked: (w) => picked = w)))));
    expect(find.text('Château Margaux Millésime 2018'), findsNothing);
    await tester.enterText(find.byType(TextField), 'cha');
    await tester.pump();
    await tester.tap(find.text('Château Margaux Millésime 2018'));
    await tester.pump();
    expect(controller.text, 'Château Margaux Millésime 2018');
    expect(picked!.id, 'm');
    expect(find.byType(ListTile), findsNothing);
  });
}
