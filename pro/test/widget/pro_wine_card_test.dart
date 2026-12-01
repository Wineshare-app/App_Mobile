import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/view/widget/pro_wine_card.dart';

void main() {
  // La police réelle (Poppins 400 / 600 / 700 : unités, nom, prix) : sans elle, flutter_test mesure avec
  // des glyphes carrés d'1 em et aucune largeur ne voudrait rien dire (motif de `pro_date_field_test.dart`).
  setUpAll(() async {
    Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );
    final poppins = FontLoader('Poppins');
    for (final w in ['Regular', 'SemiBold', 'Bold']) {
      poppins.addFont(rootBundle.load('assets/fonts/Poppins-$w.ttf'));
    }
    await poppins.load();
  });

  // À 360 dp : « 9 € / verre · 38 € / bouteil… », la 2e unité était coupée.
  testWidgets('à 360 dp, « 9 € / verre · 38 € / bouteille » s\'affiche en entier', (tester) async {
    tester.view.physicalSize = const Size(1080, 2372);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: WsDimens.hPadding),
          child: Column(children: const [
            ProWineCard(
              entry: WineEntry(id: 'e1', name: 'Château Margaux Millésime 2018', region: 'Bordeaux, France', appellation: 'Margaux AOC', country: 'FR', glassPrice: 9, bottlePrice: 38, rank: 0),
            ),
          ]),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
    for (final text in ['9 €', '/ verre', '38 €', '/ bouteille']) {
      final p = tester.renderObject<RenderParagraph>(find.text(text));
      expect(p.didExceedMaxLines, isFalse, reason: text);
      // Largeur allouée ≥ largeur du texte entier : ni points de suspension, ni coupe.
      expect(p.size.width, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity) - .01), reason: text);
    }
    // Le 1er prix en grand, le 2e en petit (p-080 / p-081).
    expect(tester.widget<Text>(find.text('9 €')).style, WsText.winePrice);
    expect(tester.widget<Text>(find.text('38 €')).style!.fontSize, lessThan(WsText.winePrice.fontSize!));
  });
}
