import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `event_form_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider, myEstablishmentProvider;
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/repository/promotion_pro_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/events/promotion_form_page.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');

/// `MediaStorage` sans Firebase : rien n'est soumis dans ces tests.
class _Storage extends MediaStorage {}

final _nature = ProPromotion(
  id: 'p1',
  title: 'Bourgognes à -25%',
  discountType: PromoDiscountType.percent,
  discountValue: 25,
  establishmentId: 'le-barav',
  startAt: DateTime(2030, 6, 1),
  validUntil: DateTime(2030, 7, 15, 23, 59, 59),
);

/// La lecture des promotions du compte échoue (réseau coupé).
class _OfflineRepo extends PromotionProRepository {
  _OfflineRepo() : super(FakeFirebaseFirestore());

  @override
  Future<List<ProPromotion>> forEstablishment(String establishmentId) async => throw StateError('hors ligne');
}

/// Routeur minimal (sans les guards de l'app) : un écran vide, le formulaire poussé dessus, le succès.
class _TestRouter extends RootStackRouter {
  @override
  final Map<String, PageFactory> pagesMap = {
    'Home': (data) => MaterialPageX<dynamic>(routeData: data, child: const Scaffold()),
    PromotionFormRoute.name: (data) =>
        MaterialPageX<dynamic>(routeData: data, child: PromotionFormPage(promotion: data.argsAs<PromotionFormRouteArgs>().promotion)),
    ProSuccessRoute.name: (data) {
      final args = data.argsAs<ProSuccessRouteArgs>();
      return MaterialPageX<dynamic>(routeData: data, child: ProSuccessPage(title: args.title, message: args.message));
    },
  };

  @override
  List<RouteConfig> get routes => [
        RouteConfig('Home', path: '/'),
        RouteConfig(PromotionFormRoute.name, path: '/promotion-form'),
        RouteConfig(ProSuccessRoute.name, path: '/pro-success'),
      ];
}

/// [router] : le formulaire n'est pas monté d'office, le test le pousse (parcours qui naviguent).
Future<Widget> _host({ProPromotion? promotion, int promotions = 0, FakeFirebaseFirestore? base, PromotionProRepository? repo, _TestRouter? router, bool premium = false}) async {
  final db = base ?? FakeFirebaseFirestore();
  for (var i = 0; i < promotions; i++) {
    await db.collection(FsCollections.promotions).add({
      'title': 'Promotion $i',
      'establishmentId': 'le-barav',
      'validUntil': Timestamp.fromDate(DateTime(2026, 6, 30)),
    });
  }
  return ProviderScope(
    overrides: [
      myEstablishmentProvider.overrideWith((_) => _est),
      isPremiumProvider.overrideWithValue(premium),
      promotionProRepositoryProvider.overrideWithValue(repo ?? PromotionProRepository(db)),
      mediaStorageProvider.overrideWithValue(_Storage()),
    ],
    child: router == null
        ? MaterialApp(builder: EasyLoading.init(), home: PromotionFormPage(promotion: promotion))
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

/// Libellés de champ : `WsFieldLabel` est un `RichText`, astérisque compris.
Finder _label(String text) => find.text(text, findRichText: true);

/// Début et Fin toujours côte à côte, sur leur propre ligne, sous la valeur (décision du contrôleur).
void _expectDatesRow(WidgetTester tester, {String? above}) {
  final start = tester.getTopLeft(_label('Début*')), end = tester.getTopLeft(_label('Fin*'));
  expect(start.dy, end.dy);
  expect(start.dx, lessThan(end.dx));
  if (above != null) expect(tester.getTopLeft(_label(above)).dy, lessThan(start.dy));
}

void main() {
  setUpAll(_loadFr);

  testWidgets('création : la grille suit le type de réduction, bouton inactif sans titre', (tester) async {
    await _pump(tester, await _host());

    expect(find.text('Créer une promotion'), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
    for (final chip in ['Pourcentage', 'Montant fixe', '2 + 1 offert']) {
      expect(find.widgetWithText(WsChip, chip), findsOneWidget);
    }
    expect(tester.widget<WsChip>(find.widgetWithText(WsChip, 'Pourcentage')).selected, isTrue);
    expect(_label('Valeur*'), findsOneWidget);
    expect(_label('À partir de X € d’achat'), findsNothing);
    _expectDatesRow(tester, above: 'Valeur*');

    // Saisie illisible (le filtre du clavier la laisse passer) : message sous le champ.
    await tester.enterText(find.widgetWithText(TextField, '30'), '1,2,3');
    await tester.pump();
    expect(find.text('Saisissez un nombre, par exemple 10 ou 10,5.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '30'), '25');
    await tester.pump();
    expect(find.text('Saisissez un nombre, par exemple 10 ou 10,5.'), findsNothing);

    await tester.tap(find.text('Montant fixe'));
    await tester.pump();
    expect(_label('Valeur*'), findsOneWidget);
    expect(_label('À partir de X € d’achat'), findsOneWidget);
    expect(tester.getTopLeft(_label('À partir de X € d’achat')).dy, tester.getTopLeft(_label('Valeur*')).dy);
    _expectDatesRow(tester, above: 'Valeur*');

    await tester.tap(find.text('2 + 1 offert'));
    await tester.pump();
    expect(_label('Valeur*'), findsNothing);
    expect(_label('À partir de X € d’achat'), findsNothing);
    _expectDatesRow(tester, above: 'Type de réduction*');

    // Changer de type conserve la saisie : elle réapparaît au retour.
    await tester.tap(find.text('Pourcentage'));
    await tester.pump();
    expect(find.text('25'), findsOneWidget);

    // Le titre manque encore (et la fin) : pas de publication possible.
    expect(_footerEnabled(tester, 'Publier la promotion'), isFalse);
  });

  testWidgets('quota atteint : « Compte Premium requis » posée sur la création, « Fermer » la ferme', (tester) async {
    final router = _TestRouter();
    await _pump(tester, await _host(promotions: 3, router: router));
    router.push(PromotionFormRoute());
    await tester.pumpAndSettle();

    expect(find.byType(PromotionFormPage), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsOneWidget);
    expect(find.text('Malheureusement, vous avez épuisé vos 3 promotions gratuites. Pour en créer plus, il faut un compte Premium.', findRichText: true),
        findsOneWidget);

    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Compte Premium requis'), findsNothing);
    expect(find.byType(PromotionFormPage), findsNothing);
  });

  testWidgets('quota atteint mais compte Premium : aucune modale, le formulaire reste ouvert', (tester) async {
    final router = _TestRouter();
    await _pump(tester, await _host(promotions: 3, premium: true, router: router));
    router.push(PromotionFormRoute());
    await tester.pumpAndSettle();

    expect(find.byType(PromotionFormPage), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
  });

  testWidgets('quota illisible : le formulaire reste ouvert, sans erreur', (tester) async {
    await _pump(tester, await _host(repo: _OfflineRepo()));

    expect(find.text('Créer une promotion'), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
  });

  testWidgets('modification : préremplie, jamais de modale de quota', (tester) async {
    await _pump(tester, await _host(promotion: _nature, promotions: 3));

    // En-tête et bouton portent le même libellé « Modifier la promotion ».
    expect(find.text('Modifier la promotion'), findsNWidgets(2));
    expect(find.text('Bourgognes à -25%'), findsOneWidget);
    expect(tester.widget<WsChip>(find.widgetWithText(WsChip, 'Pourcentage')).selected, isTrue);
    expect(find.text('25'), findsOneWidget);
    // Dates affichées AVEC l'année : `DateTimeField` relit le texte, sans année la date tombait en 1970.
    expect(find.text('01/06/30'), findsOneWidget);
    expect(find.text('15/07/30'), findsOneWidget);
    expect(find.text('Compte Premium requis'), findsNothing);
    expect(_footerEnabled(tester, 'Modifier la promotion'), isTrue);
  });

  testWidgets('modification enregistrée : le document change, l\'écran de succès remplace le formulaire', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.promotions).doc('p1').set({'title': 'Bourgognes à -25%', 'establishmentId': 'le-barav', 'establishmentName': 'Le Barav'});
    final router = _TestRouter();
    await _pump(tester, await _host(base: db, router: router));
    router.push(PromotionFormRoute(promotion: _nature));
    await tester.pumpAndSettle();

    // Le champ « Valeur », repéré par son indice « 30 ».
    await tester.enterText(find.widgetWithText(TextField, '30'), '40');
    await tester.pump();
    await tester.tap(find.widgetWithText(Button, 'Modifier la promotion'));
    await tester.pumpAndSettle();

    final data = (await db.collection(FsCollections.promotions).doc('p1').get()).data()!;
    expect(data['badge'], '-40%');
    expect(data['establishmentName'], 'Le Barav');
    expect(find.text('Promotion modifiée'), findsOneWidget);
    expect(find.byType(PromotionFormPage), findsNothing);
  });
}
