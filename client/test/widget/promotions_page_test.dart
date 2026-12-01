import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/view/page/promotions/promotion_page.dart';
import 'package:wineshare/view/page/promotions/promotions_page.dart';
import 'package:wineshare/view/widget/explore_cards.dart';

import 'explore_fixtures.dart';

/// Pages Promotions p-045 / p-046, textes rendus avec les vraies traductions françaises.
void main() {
  late FakeFirebaseFirestore db;
  late List<Map<String, Object?>> stats;

  setUpAll(loadFrenchTranslations);

  setUp(() async {
    db = FakeFirebaseFirestore();
    stats = [];
    await seedExplore(db);
  });

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...exploreOverrides(db),
        statsRecorderProvider.overrideWithValue(StatsRecorder((payload) async => stats.add(payload))),
      ],
      child: MaterialApp(home: page),
    ));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('liste : seules les promotions actives d’établissements visibles, lieu joint, validité sans l’année', (tester) async {
    await pump(tester, const PromotionsPage());
    expect(find.text('Promotions'), findsOneWidget);
    expect(find.text('-30% sur les vins nature'), findsOneWidget);
    expect(find.text('Finie'), findsNothing);
    expect(find.text('Cachée'), findsNothing);
    expect(find.widgetWithText(ExploreRedPill, '-30%'), findsOneWidget);
    expect(find.text('Le Barav, Paris 3e'), findsOneWidget);
    expect(find.text("Valable jusqu'au 1er juillet"), findsOneWidget);
  });

  testWidgets('fiche : titre, pastille, validité avec l’année, « Voir l’établissement », une vue mesurée', (tester) async {
    await pump(tester, const PromotionPage(id: 'active'));
    expect(find.text('-30% sur les vins nature'), findsOneWidget);
    expect(find.widgetWithText(ExploreRedPill, '-30%'), findsOneWidget);
    expect(find.text("Valable jusqu'au 1er juillet ${kActivePromoEnd.year}"), findsOneWidget);
    expect(find.text("Voir l'établissement"), findsOneWidget);
    expect(stats, [
      {'metric': 'promoView', 'targetId': 'active'},
    ]);
  });

  testWidgets('fiche : le seuil d’achat est affiché (montant fixe), pas sans seuil', (tester) async {
    await db.collection(FsCollections.promotions).doc('seuil').set({
      'title': '10 € sur les vins nature', 'badge': '10 €', 'establishmentId': 'le-barav',
      'validUntil': Timestamp.fromDate(kActivePromoEnd), 'minPurchase': 50,
    });
    await db.collection(FsCollections.promotions).doc('seuil-decimal').set({
      'title': '5 € de réduction', 'badge': '5 €', 'establishmentId': 'le-barav', 'minPurchase': 9.5,
    });

    await pump(tester, const PromotionPage(id: 'seuil'));
    expect(find.text('À partir de 50 € d’achat'), findsOneWidget);

    await pump(tester, const PromotionPage(id: 'seuil-decimal'));
    expect(find.text('À partir de 9,50 € d’achat'), findsOneWidget);

    await pump(tester, const PromotionPage(id: 'active'));
    expect(find.textContaining('d’achat'), findsNothing);
  });

  testWidgets('fiche : id inconnu → promotion indisponible', (tester) async {
    await pump(tester, const PromotionPage(id: 'nope'));
    expect(find.text('Promotion indisponible'), findsOneWidget);
  });
}
