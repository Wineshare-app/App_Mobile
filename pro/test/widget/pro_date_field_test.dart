import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Monte le champ seul, bornes en 2030 : le sélecteur s'ouvre sur septembre 2030, quel que soit le jour du test.
Future<void> _pick(WidgetTester tester, {required bool showTime, required ValueChanged<DateTime> onChanged}) async {
  await tester.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: ProDateField(
          label: 'Début',
          hint: 'indice',
          showTime: showTime,
          firstDate: DateTime(2030, 9, 1),
          lastDate: DateTime(2030, 12, 31),
          onChanged: onChanged,
        ),
      ),
    ),
  ));
  await tester.tap(find.text('indice'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('30'));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  if (showTime) {
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }
}

void main() {
  // La police réelle de la valeur (`WsText.body`, Poppins 400) : sans elle, flutter_test mesure avec des
  // glyphes carrés d'1 em et aucune largeur ne voudrait rien dire.
  setUpAll(() async {
    await (FontLoader('Poppins')..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))).load();
  });

  // `DateTimeField` renvoie la valeur RELUE depuis le texte affiché ;
  // un format sans année la faisait tomber en 1970 (« Le début doit être dans le futur »).
  testWidgets('date et heure choisies au sélecteur : l\'année est conservée', (tester) async {
    DateTime? picked;
    await _pick(tester, showTime: true, onChanged: (d) => picked = d);

    expect(picked, isNotNull);
    expect((picked!.year, picked!.month, picked!.day), (2030, 9, 30));
    expect(find.textContaining('30/09/30 '), findsOneWidget);
  });

  testWidgets('date seule : l\'année est conservée', (tester) async {
    DateTime? picked;
    await _pick(tester, showTime: false, onChanged: (d) => picked = d);

    expect(picked, DateTime(2030, 9, 30));
    expect(find.text('30/09/30'), findsOneWidget);
  });

  testWidgets('libellé `WsFieldLabel` à astérisque rouge, sans ligne de titre vide sous lui', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(home: Scaffold(body: ProDateField(label: 'Début', hint: 'indice', showTime: false, onChanged: (_) {}))),
    ));

    final labelFinder = find.text('Début*', findRichText: true);
    final star = (tester.widget<RichText>(labelFinder).text as TextSpan).children!.single as TextSpan;
    // Même astérisque rouge que tous les autres champs obligatoires.
    expect(star.style!.color, WsColor.danger);

    final label = tester.getRect(labelFinder);
    final field = tester.getRect(find.byType(TextField));
    // Une ligne de titre vide (`fieldName: ""` de `FormDateField`) sous un `WsFieldLabel` creusait plus
    // d'une hauteur de libellé d'écart.
    expect(field.top - label.bottom, lessThan(label.height));
  });

  // À 360 dp : « 30/09/26 18h0… », les minutes étaient coupées.
  testWidgets('à 360 dp, « 30/09/26 18h00 » tient entier dans une demi-colonne de p-086', (tester) async {
    tester.view.physicalSize = const Size(1080, 2372);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // Début | Fin : (360 − 2 marges latérales − gouttière de 12) / 2, comme `event_form_page.dart`.
    const column = (360 - 2 * WsDimens.hPadding - 12) / 2;
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: column,
              child: ProDateField(label: 'Début', hint: 'indice', showTime: true, value: DateTime(2026, 9, 30, 18), onChanged: (_) {}),
            ),
          ),
        ),
      ),
    ));

    expect(find.text('30/09/26 18h00'), findsOneWidget);
    final editable = tester.allRenderObjects.whereType<RenderEditable>().single;
    // Largeur du texte entier (curseur compris) contre la largeur visible du champ.
    expect(editable.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(editable.size.width));
  });
}
