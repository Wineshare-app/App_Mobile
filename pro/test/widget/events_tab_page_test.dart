import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `pro_cards_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/repository/event_pro_repository.dart';
import 'package:wineshare_pro/repository/promotion_pro_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/events/events_tab_page.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';
import 'package:wineshare_pro/view/widget/pro_event_card.dart';
import 'package:wineshare_pro/view/widget/pro_promo_card.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');

/// Routeur minimal (sans les guards de l'app) : l'onglet à la racine, l'écran de succès au-dessus.
class _TestRouter extends RootStackRouter {
  @override
  final Map<String, PageFactory> pagesMap = {
    'Tab': (data) => MaterialPageX<dynamic>(routeData: data, child: const Scaffold(body: EventsTabPage())),
    ProSuccessRoute.name: (data) {
      final args = data.argsAs<ProSuccessRouteArgs>();
      return MaterialPageX<dynamic>(routeData: data, child: ProSuccessPage(title: args.title, message: args.message));
    },
  };

  @override
  List<RouteConfig> get routes => [RouteConfig('Tab', path: '/'), RouteConfig(ProSuccessRoute.name, path: '/pro-success')];
}

/// Les deux repositories tapent la même base factice : l'écran ne lit que ce que le compte possède.
/// [routed] : sous `_TestRouter`, pour les parcours qui poussent une route (`context.router`).
Future<Widget> _host({
  EstablishmentModel? establishment = _est,
  int events = 0,
  int promotions = 0,
  FakeFirebaseFirestore? base,
  bool routed = false,
  bool premium = false,
}) async {
  final db = base ?? FakeFirebaseFirestore();
  for (var i = 0; i < events; i++) {
    await db.collection(FsCollections.events).add({
      'title': 'Évènement $i',
      'establishmentId': 'le-barav',
      'startAt': Timestamp.fromDate(DateTime(2026, 6, 14 + i, 19)),
      'capacity': 30,
      'registeredCount': 22,
    });
  }
  for (var i = 0; i < promotions; i++) {
    await db.collection(FsCollections.promotions).add({
      'title': 'Promotion $i',
      'establishmentId': 'le-barav',
      'validUntil': Timestamp.fromDate(DateTime(2026, 6, 30)),
    });
  }
  return ProviderScope(
    overrides: [
      myEstablishmentProvider.overrideWith((_) => establishment),
      isPremiumProvider.overrideWithValue(premium),
      eventProRepositoryProvider.overrideWithValue(EventProRepository(db)),
      promotionProRepositoryProvider.overrideWithValue(PromotionProRepository(db)),
    ],
    child: routed
        ? _routedApp(_TestRouter())
        : MaterialApp(builder: EasyLoading.init(), home: const Scaffold(body: EventsTabPage())),
  );
}

Widget _routedApp(_TestRouter router) =>
    MaterialApp.router(routerDelegate: router.delegate(), routeInformationParser: router.defaultRouteParser(), builder: EasyLoading.init());

/// Deux pompes : la première monte l'écran, la seconde laisse les `FutureProvider` se résoudre.
Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.pumpWidget(host);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(_loadFr);

  testWidgets('sans fiche : « Compléter ma fiche », ni bouton de création ni bandeau', (tester) async {
    await _pump(tester, await _host(establishment: null));

    expect(find.text('Compléter ma fiche'), findsOneWidget);
    expect(find.text('Créer un évènement'), findsNothing);
    expect(find.byType(QuotaBanner), findsNothing);
  });

  testWidgets('avec fiche : les cartes, le bouton et le bandeau', (tester) async {
    await _pump(tester, await _host(events: 2));

    expect(find.byType(ProEventCard), findsNWidgets(2));
    expect(find.text('Créer un évènement'), findsOneWidget);
    // Le bandeau ferme la liste, sous les cartes (p-083) : hors écran tant qu'on n'a pas fait
    // défiler, donc pas encore monté — c'est bien le `dragUntilVisible` qui le prouve.
    await tester.dragUntilVisible(find.byType(QuotaBanner), find.byType(ListView), const Offset(0, -100));
    expect(find.byType(QuotaBanner), findsOneWidget);
  });

  testWidgets("le compteur d'inscrits suit les inscriptions des clients pendant que l'écran est ouvert", (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, await _host(events: 1, base: db));
    expect(find.text('22 / 30 inscrits'), findsOneWidget);

    // Un client réserve : `registeredCount` est écrit côté client, sans que le pro ne touche à rien.
    final doc = (await db.collection(FsCollections.events).get()).docs.single.reference;
    await doc.update({'registeredCount': FieldValue.increment(1)});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('23 / 30 inscrits'), findsOneWidget);
    expect(find.text('22 / 30 inscrits'), findsNothing);
  });

  testWidgets('compte Premium : aucun bandeau de quota, ni sur les évènements ni sur les promotions', (tester) async {
    // Écran haut : toute la liste est montée, un éventuel bandeau (en bas de liste) le serait aussi.
    await tester.binding.setSurfaceSize(const Size(420, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pump(tester, await _host(events: 3, promotions: 3, premium: true));

    expect(find.byType(ProEventCard), findsNWidgets(3));
    expect(find.byType(QuotaBanner), findsNothing);

    await tester.tap(find.text('Promotions'));
    await tester.pumpAndSettle();
    expect(find.byType(ProPromoCard), findsNWidgets(3));
    expect(find.byType(QuotaBanner), findsNothing);
  });

  testWidgets('compte Premium, liste vide : le bouton de création reste, sans bandeau', (tester) async {
    await _pump(tester, await _host(premium: true));

    expect(find.text('Aucun évènement'), findsOneWidget);
    expect(find.text('Créer un évènement'), findsOneWidget);
    expect(find.byType(QuotaBanner), findsNothing);
  });

  testWidgets('liste vide : le bouton et le bandeau restent au-dessus de l\'état vide', (tester) async {
    await _pump(tester, await _host());

    expect(find.text('Aucun évènement'), findsOneWidget);
    expect(find.text('Créer un évènement'), findsOneWidget);
    expect(find.byType(QuotaBanner), findsOneWidget);
  });

  testWidgets('le 2e sous-onglet montre les promotions', (tester) async {
    await _pump(tester, await _host(events: 2, promotions: 1));

    await tester.tap(find.text('Promotions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ProPromoCard), findsOneWidget);
    expect(find.byType(ProEventCard), findsNothing);
    // Le libellé du bouton suit le sous-onglet — et le bandeau aussi (la coquille « promotion »
    // du bandeau des évènements de p-083 n'est pas reprise).
    expect(find.text('Créer une promotion'), findsOneWidget);
    expect(tester.widget<QuotaBanner>(find.byType(QuotaBanner)).before, contains('promotion'));
  });

  testWidgets('« Modifier » : modale p-085, « Annuler » ne navigue pas', (tester) async {
    await _pump(tester, await _host(events: 1));

    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier l’évènement ?'), findsOneWidget);
    expect(find.text('Les utilisateurs seront informés des changements importants.'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier l’évènement ?'), findsNothing);
    expect(find.byType(ProEventCard), findsOneWidget);
  });

  testWidgets('« Supprimer » : modale p-084, le document part et l\'écran de succès s\'affiche', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, await _host(events: 1, base: db, routed: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer l’évènement ?'), findsOneWidget);
    expect(
      find.text('Cette action entraînera la perte de toutes les données associées à l’évènement. '
          'Les utilisateurs seront informés de l’annulation et seront recrédités si nécessaire.'),
      findsOneWidget,
    );

    // Le bouton de la modale, posé au-dessus du lien de la carte.
    await tester.tap(find.text('Supprimer').last);
    await tester.pumpAndSettle();

    expect((await db.collection(FsCollections.events).get()).docs, isEmpty);
    expect(find.text('Évènement supprimé'), findsOneWidget);
    expect(find.text('Terminer'), findsOneWidget);
  });

  /// Le sous-onglet Promotions, chargé.
  Future<void> openPromotions(WidgetTester tester) async {
    await tester.tap(find.text('Promotions'));
    await tester.pumpAndSettle();
  }

  testWidgets('promotion, « Modifier » : modale p-107, « Annuler » ne navigue pas', (tester) async {
    await _pump(tester, await _host(promotions: 1));
    await openPromotions(tester);

    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier la promotion ?'), findsOneWidget);
    expect(find.text('Les changements sur la promotion prendront effet immédiatement après que la modification soit soumise.'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier la promotion ?'), findsNothing);
    expect(find.byType(ProPromoCard), findsOneWidget);
  });

  testWidgets('promotion, « Supprimer » : modale p-106, le document part et l\'écran de succès s\'affiche', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, await _host(promotions: 1, base: db, routed: true));
    await tester.pumpAndSettle();
    await openPromotions(tester);

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer la promotion ?'), findsOneWidget);
    expect(find.text('Cette action entraînera la perte de toutes les données associées à la promotion.'), findsOneWidget);

    // Le bouton de la modale, posé au-dessus du lien de la carte.
    await tester.tap(find.text('Supprimer').last);
    await tester.pumpAndSettle();

    expect((await db.collection(FsCollections.promotions).get()).docs, isEmpty);
    expect(find.text('Promotion supprimée'), findsOneWidget);
  });
}
