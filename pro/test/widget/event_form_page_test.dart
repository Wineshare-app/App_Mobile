import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider, myEstablishmentProvider;
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/repository/event_pro_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/events/event_form_page.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');

/// `MediaStorage` sans Firebase : rien n'est soumis dans ces tests.
class _Storage extends MediaStorage {}

final _atelier = EventModel(
  id: 'e1',
  title: 'Atelier accords mets-vins',
  category: EventCategory.atelier,
  establishmentId: 'le-barav',
  capacity: 12,
  paidOnSite: false,
  registeredCount: 4,
  startAt: DateTime(2030, 10, 3, 19),
  endAt: DateTime(2030, 10, 3, 22),
);

/// L'écriture attend [gate] : de quoi quitter l'écran pendant l'envoi.
class _SlowRepo extends EventProRepository {
  final gate = Completer<void>();
  _SlowRepo(FakeFirebaseFirestore super.db);

  @override
  Future<void> updateFields(String id, Map<String, dynamic> fields, {required String establishmentId}) async {
    await gate.future;
    return super.updateFields(id, fields, establishmentId: establishmentId);
  }
}

/// La lecture des évènements du compte échoue (réseau coupé).
class _OfflineRepo extends EventProRepository {
  _OfflineRepo() : super(FakeFirebaseFirestore());

  @override
  Stream<List<EventModel>> watchForEstablishment(String establishmentId) => Stream.error(StateError('hors ligne'));
}

/// Routeur minimal (sans les guards de l'app) : un écran vide, le formulaire poussé dessus, le succès.
class _TestRouter extends RootStackRouter {
  @override
  final Map<String, PageFactory> pagesMap = {
    'Home': (data) => MaterialPageX<dynamic>(routeData: data, child: const Scaffold()),
    EventFormRoute.name: (data) => MaterialPageX<dynamic>(routeData: data, child: EventFormPage(event: data.argsAs<EventFormRouteArgs>().event)),
    ProSuccessRoute.name: (data) {
      final args = data.argsAs<ProSuccessRouteArgs>();
      return MaterialPageX<dynamic>(routeData: data, child: ProSuccessPage(title: args.title, message: args.message));
    },
  };

  @override
  List<RouteConfig> get routes => [
        RouteConfig('Home', path: '/'),
        RouteConfig(EventFormRoute.name, path: '/event-form'),
        RouteConfig(ProSuccessRoute.name, path: '/pro-success'),
      ];
}

/// [router] : le formulaire n'est pas monté d'office, le test le pousse (parcours qui naviguent).
Future<Widget> _host({EventModel? event, int events = 0, FakeFirebaseFirestore? base, EventProRepository? repo, _TestRouter? router, bool premium = false}) async {
  final db = base ?? FakeFirebaseFirestore();
  for (var i = 0; i < events; i++) {
    await db.collection(FsCollections.events).add({
      'title': 'Évènement $i',
      'establishmentId': 'le-barav',
      'startAt': Timestamp.fromDate(DateTime(2026, 6, 14 + i, 19)),
      'capacity': 30,
    });
  }
  return ProviderScope(
    overrides: [
      myEstablishmentProvider.overrideWith((_) => _est),
      isPremiumProvider.overrideWithValue(premium),
      eventProRepositoryProvider.overrideWithValue(repo ?? EventProRepository(db)),
      mediaStorageProvider.overrideWithValue(_Storage()),
    ],
    child: router == null
        ? MaterialApp(builder: EasyLoading.init(), home: EventFormPage(event: event))
        : MaterialApp.router(routerDelegate: router.delegate(), routeInformationParser: router.defaultRouteParser(), builder: EasyLoading.init()),
  );
}

/// Écran haut : tout le formulaire est monté, sans défilement.
Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(420, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(host);
  await tester.pumpAndSettle();
}

bool _footerEnabled(WidgetTester tester, String label) => tester.widget<Button>(find.widgetWithText(Button, label)).enabled;

void main() {
  setUpAll(_loadFr);

  testWidgets('création : bouton inactif tant que les dates manquent', (tester) async {
    await _pump(tester, await _host());

    expect(find.text('Créer un évènement'), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
    expect(_footerEnabled(tester, 'Publier l’évènement'), isFalse);

    await tester.enterText(find.widgetWithText(TextField, 'Soirée dégustation Bordeaux'), 'Soirée Bordeaux');
    await tester.tap(find.text('Soirée'));
    await tester.enterText(find.widgetWithText(TextField, '30'), '30');
    await tester.pump();

    // Les dates (FormDateField) ne se pilotent pas simplement ici : `event_draft_test` couvre la suite.
    expect(_footerEnabled(tester, 'Publier l’évènement'), isFalse);
  });

  testWidgets('création : formulaire modifié, le retour demande confirmation', (tester) async {
    await _pump(tester, await _host());
    await tester.enterText(find.widgetWithText(TextField, 'Soirée dégustation Bordeaux'), 'Soirée Bordeaux');
    await tester.pump();

    await tester.tap(find.byType(ButtonBack));
    await tester.pumpAndSettle();
    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Quitter sans enregistrer ?'), findsNothing);
    expect(find.text('Soirée Bordeaux'), findsOneWidget);
  });

  testWidgets('quota atteint : « Compte Premium requis » posée sur la création, « Fermer » la ferme', (tester) async {
    final router = _TestRouter();
    await _pump(tester, await _host(events: 3, router: router));
    router.push(EventFormRoute());
    await tester.pumpAndSettle();

    expect(find.byType(EventFormPage), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsOneWidget);
    expect(find.text('Malheureusement, vous avez épuisé vos 3 évènements. Pour en créer plus, il faut un compte Premium.', findRichText: true),
        findsOneWidget);

    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Compte Premium requis'), findsNothing);
    expect(find.byType(EventFormPage), findsNothing);
  });

  testWidgets('quota atteint mais compte Premium : aucune modale, le formulaire reste ouvert', (tester) async {
    final router = _TestRouter();
    await _pump(tester, await _host(events: 3, premium: true, router: router));
    router.push(EventFormRoute());
    await tester.pumpAndSettle();

    expect(find.byType(EventFormPage), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
  });

  testWidgets('quota illisible : le formulaire reste ouvert, sans erreur', (tester) async {
    await _pump(tester, await _host(repo: _OfflineRepo()));

    expect(find.text('Créer un évènement'), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
  });

  testWidgets('modification : préremplie, jamais de modale de quota', (tester) async {
    await _pump(tester, await _host(event: _atelier, events: 3));

    // En-tête et bouton portent le même libellé « Modifier l’évènement ».
    expect(find.text('Modifier l’évènement'), findsNWidgets(2));
    expect(find.text('Atelier accords mets-vins'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('03/10/30 19h00'), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
    // Rien de modifié, mais tout est valide : l'enregistrement reste possible.
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isTrue);
  });

  testWidgets('modification : moins de places que d\'inscrits, message sous le champ', (tester) async {
    await _pump(tester, await _host(event: _atelier));

    await tester.enterText(find.widgetWithText(TextField, '12'), '2');
    await tester.pump();

    expect(find.text('Déjà 4 inscrits : prévoyez au moins autant de places.'), findsOneWidget);
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isFalse);
  });

  /// Le document `e1` en base, propriété du compte, 4 inscrits.
  Future<FakeFirebaseFirestore> seedAtelier() async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.events).doc('e1').set({'title': 'Atelier accords mets-vins', 'establishmentId': 'le-barav', 'registeredCount': 4});
    return db;
  }

  testWidgets('modification enregistrée : le document change, l\'écran de succès remplace le formulaire', (tester) async {
    final db = await seedAtelier();
    final router = _TestRouter();
    await _pump(tester, await _host(base: db, router: router));
    router.push(EventFormRoute(event: _atelier));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Atelier accords mets-vins'), 'Atelier bis');
    await tester.pump();
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pumpAndSettle();

    final data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data['title'], 'Atelier bis');
    expect(data['registeredCount'], 4);
    expect(find.text('Évènement modifié'), findsOneWidget);
    expect(find.byType(EventFormPage), findsNothing);
  });

  testWidgets('écran quitté pendant l\'enregistrement : aucune erreur, aucun écran de succès', (tester) async {
    final repo = _SlowRepo(await seedAtelier());
    final router = _TestRouter();
    await _pump(tester, await _host(repo: repo, router: router));
    router.push(EventFormRoute(event: _atelier));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Atelier accords mets-vins'), 'Atelier bis');
    await tester.pump();
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pump();
    // Pendant l'envoi, le retour ne demande pas confirmation.
    await tester.tap(find.byType(ButtonBack));
    await tester.pumpAndSettle();
    expect(find.byType(EventFormPage), findsNothing);

    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Évènement modifié'), findsNothing);
  });

  testWidgets('prix sur place : question sans réponse, bouton inactif ; « Non » l\'active et écrit false / null', (tester) async {
    final db = await seedAtelier();
    final router = _TestRouter();
    await _pump(tester, await _host(base: db, router: router));
    router.push(EventFormRoute(event: _atelier.copyWith(paidOnSite: null)));
    await tester.pumpAndSettle();

    expect(find.textContaining('Payant sur place', findRichText: true), findsOneWidget);
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isFalse);

    await tester.tap(find.text('Non'));
    await tester.pump();
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isTrue);
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pumpAndSettle();

    final data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data['paidOnSite'], false);
    expect(data['onSitePrice'], isNull);
  });

  testWidgets('prix sur place : « Oui » puis 12,50 écrit 12.5 ; 0 affiche l\'erreur', (tester) async {
    final db = await seedAtelier();
    final router = _TestRouter();
    await _pump(tester, await _host(base: db, router: router));
    router.push(EventFormRoute(event: _atelier));
    await tester.pumpAndSettle();

    expect(find.textContaining('Prix sur place', findRichText: true), findsNothing);
    await tester.tap(find.text('Oui'));
    await tester.pump();
    expect(find.textContaining('Prix sur place', findRichText: true), findsOneWidget);
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isFalse);

    await tester.enterText(find.widgetWithText(TextField, '15'), '0');
    await tester.pump();
    expect(find.text('Indiquez un prix supérieur à 0, par exemple 15 ou 12,50.'), findsOneWidget);
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isFalse);

    await tester.enterText(find.widgetWithText(TextField, '0'), '12,50');
    await tester.pump();
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pumpAndSettle();

    final data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data['paidOnSite'], true);
    expect(data['onSitePrice'], 12.5);
  });

  testWidgets('lien de réservation : facultatif (rien écrit sans lien), erreur si http, https écrit, effacement en null', (tester) async {
    final db = await seedAtelier();
    final router = _TestRouter();
    await _pump(tester, await _host(base: db, router: router));
    router.push(EventFormRoute(event: _atelier));
    await tester.pumpAndSettle();

    final field = find.widgetWithText(TextField, 'https://…');
    expect(find.textContaining('Lien de réservation', findRichText: true), findsOneWidget);
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isTrue);

    await tester.enterText(field, 'http://example.com');
    await tester.pump();
    expect(find.text('Indiquez un lien commençant par https://.'), findsOneWidget);
    expect(_footerEnabled(tester, 'Modifier l’évènement'), isFalse);

    await tester.enterText(field, 'https://billetterie.example.com/x');
    await tester.pump();
    expect(find.text('Indiquez un lien commençant par https://.'), findsNothing);
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pumpAndSettle();
    var data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data['registrationUrl'], 'https://billetterie.example.com/x');

    router.push(EventFormRoute(event: _atelier.copyWith(registrationUrl: 'https://billetterie.example.com/x')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'https://billetterie.example.com/x'), '');
    await tester.pump();
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pumpAndSettle();
    data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data.containsKey('registrationUrl'), isTrue);
    expect(data['registrationUrl'], isNull);
  });

  testWidgets('lien de réservation : sans lien saisi, la clé n\'est pas envoyée', (tester) async {
    final db = await seedAtelier();
    final router = _TestRouter();
    await _pump(tester, await _host(base: db, router: router));
    router.push(EventFormRoute(event: _atelier));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Button, 'Modifier l’évènement'));
    await tester.pumpAndSettle();
    final data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data.containsKey('registrationUrl'), isFalse);
  });
}
