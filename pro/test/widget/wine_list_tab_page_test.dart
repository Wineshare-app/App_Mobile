import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider, myEstablishmentProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/wine_list/wine_list_tab_page.dart';
import 'package:wineshare_pro/view/widget/pro_wine_card.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';

import '../support/spy_router.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');

/// [wines] entrées de carte du Barav, `rank` = position ; la première porte l'origine et le prix de p-080.
Future<Widget> _host({EstablishmentModel? establishment = _est, int wines = 0, FakeFirebaseFirestore? base, bool premium = false, SpyRouter? spy}) async {
  final db = base ?? FakeFirebaseFirestore();
  for (var i = 0; i < wines; i++) {
    await db.collection(FsCollections.establishments).doc('le-barav').collection('wineList').doc('e$i').set({
      'name': 'Vin $i',
      'region': 'Bordeaux, France',
      'appellation': 'Margaux AOC',
      'country': 'FR',
      'glassPrice': 12,
      'rank': i,
    });
  }
  return ProviderScope(
    overrides: [
      myEstablishmentProvider.overrideWith((_) => establishment),
      isPremiumProvider.overrideWithValue(premium),
      wineListRepositoryProvider.overrideWithValue(WineListRepository(db)),
    ],
    child: withSpyRouter(spy ?? SpyRouter(), MaterialApp(builder: EasyLoading.init(), home: const Scaffold(body: WineListTabPage()))),
  );
}

/// Écran haut : les 7 cartes et le bandeau sont montés, sans défilement.
Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(420, 2000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(host);
  await tester.pumpAndSettle();
}

/// Opacité appliquée à la carte de [name] (1 si aucune).
double _opacityOf(WidgetTester tester, String name) {
  final card = find.ancestor(of: find.text(name), matching: find.byType(ProWineCard));
  final opacities = tester.widgetList<Opacity>(find.descendant(of: card, matching: find.byType(Opacity)));
  return opacities.isEmpty ? 1 : opacities.first.opacity;
}

void main() {
  setUpAll(_loadFr);

  testWidgets('2 vins : sous-titre, aucun bandeau', (tester) async {
    await _pump(tester, await _host(wines: 2));

    expect(find.text('Ma carte des vins'), findsOneWidget);
    expect(find.text('2 vins · glisser pour réordonner'), findsOneWidget);
    expect(find.byType(ProWineCard), findsNWidgets(2));
    expect(find.byType(QuotaBanner), findsNothing);
  });

  testWidgets('7 vins : le bandeau une fois, les 6e et 7e cartes grisées', (tester) async {
    await _pump(tester, await _host(wines: 7));

    expect(find.text('7 vins · glisser pour réordonner'), findsOneWidget);
    expect(find.byType(QuotaBanner), findsOneWidget);
    expect(find.textContaining('Affichage limité à 5 vins', findRichText: true), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      expect(_opacityOf(tester, 'Vin $i'), 1, reason: 'Vin $i');
    }
    // Au-delà du plafond, les vins restent listés mais grisés.
    expect(_opacityOf(tester, 'Vin 5'), .45);
    expect(_opacityOf(tester, 'Vin 6'), .45);
    // Le bandeau est posé juste au-dessus de la 6e carte, la première grisée.
    expect(tester.getTopLeft(find.byType(QuotaBanner)).dy, lessThan(tester.getTopLeft(find.text('Vin 5')).dy));
    expect(tester.getTopLeft(find.byType(QuotaBanner)).dy, greaterThan(tester.getTopLeft(find.text('Vin 4')).dy));
  });

  testWidgets('compte Premium, 8 vins : aucun bandeau, aucune carte grisée', (tester) async {
    await _pump(tester, await _host(wines: 8, premium: true));

    expect(find.text('8 vins · glisser pour réordonner'), findsOneWidget);
    expect(find.byType(QuotaBanner), findsNothing);
    for (var i = 0; i < 8; i++) {
      expect(_opacityOf(tester, 'Vin $i'), 1, reason: 'Vin $i');
    }
  });

  testWidgets('carte : origine avec drapeau, prix et unité', (tester) async {
    await _pump(tester, await _host(wines: 1));

    expect(find.text('1 vin · glisser pour réordonner'), findsOneWidget);
    expect(find.text('🇫🇷 Bordeaux, France • Margaux AOC'), findsOneWidget);
    expect(find.text('12 €'), findsOneWidget);
    expect(find.text('/ verre'), findsOneWidget);
    expect(find.text('/ bouteille'), findsNothing);
  });

  testWidgets('carte vide : l\'état vide, le bouton d\'ajout reste', (tester) async {
    await _pump(tester, await _host());

    expect(find.text('Votre carte est vide'), findsOneWidget);
    expect(find.byIcon(WsGlyphs.addCircle), findsOneWidget);
  });

  testWidgets('sans fiche : « Compléter ma fiche », pas de bouton d\'ajout', (tester) async {
    await _pump(tester, await _host(establishment: null));

    expect(find.text('Compléter ma fiche'), findsOneWidget);
    expect(find.byIcon(WsGlyphs.addCircle), findsNothing);
    expect(find.byIcon(WsGlyphs.documentUpload), findsNothing);
  });

  testWidgets('avec fiche : l\'icône d\'import pousse WineImportRoute', (tester) async {
    final spy = SpyRouter();
    await _pump(tester, await _host(spy: spy));

    expect(find.byTooltip('Importer votre carte'), findsOneWidget); // même libellé que l'écran
    await tester.tap(find.byIcon(WsGlyphs.documentUpload));
    await tester.pump();

    expect(spy.pushed.single, isA<WineImportRoute>());
  });

  testWidgets('glisser la 1re carte sous la 2e : l\'ordre est écrit en base', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, await _host(wines: 3, base: db));

    final first = tester.getCenter(find.text('Vin 0'));
    final gesture = await tester.startGesture(first);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    // Au-delà du centre de la 2e carte : la 1re passe dessous.
    final below = tester.getCenter(find.text('Vin 1')).dy - first.dy + 40;
    await gesture.moveBy(Offset(0, below / 2));
    await tester.pump();
    await gesture.moveBy(Offset(0, below / 2));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final docs = (await db.collection(FsCollections.establishments).doc('le-barav').collection('wineList').orderBy('rank').get()).docs;
    expect(docs.map((d) => d.id), ['e1', 'e0', 'e2']);
    expect(tester.getTopLeft(find.text('Vin 1')).dy, lessThan(tester.getTopLeft(find.text('Vin 0')).dy));
  });
}
