import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

void main() {
  testWidgets('textes, note, boutons', (tester) async {
    final calls = <String>[];
    var rating = 0.0;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: StatefulBuilder(builder: (context, setState) => Scaffold(body: WsPublishSuccess(
      title: 'Dégustation publiée !', message: 'Votre dégustation est visible dans le feed de la communauté.',
      ratePrefix: 'Notez votre expérience chez ', placeName: 'Le Barav', rating: rating, onRating: (v) => setState(() => rating = v),
      submitLabel: 'Valider ma note', laterLabel: 'Plus tard', onSubmit: () => calls.add('submit'), onLater: () => calls.add('later')))))));
    expect(find.text('Dégustation publiée !'), findsOneWidget);
    expect(find.textContaining('Le Barav'), findsOneWidget);
    expect(tester.widget<Button>(find.widgetWithText(Button, 'Valider ma note')).enabled, isFalse);
    await tester.tap(find.byIcon(WsGlyphs.starRoundedFilled).at(4));
    await tester.pump();
    expect(find.text('5/5'), findsOneWidget);
    expect(tester.widget<Button>(find.widgetWithText(Button, 'Valider ma note')).enabled, isTrue);
    await tester.tap(find.text('Valider ma note'));
    await tester.tap(find.text('Plus tard'));
    expect(calls, ['submit', 'later']);
  });
}
