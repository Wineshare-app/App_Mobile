import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/config/settings.config.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider;
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/premium_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// Routeur minimal (sans les guards de l'app) : la section à la racine, p-097 au-dessus.
class _TestRouter extends RootStackRouter {
  @override
  final Map<String, PageFactory> pagesMap = {
    'Home': (data) => MaterialPageX<dynamic>(routeData: data, child: const Scaffold(body: SettingsBillingSection())),
    PremiumRoute.name: (data) => MaterialPageX<dynamic>(routeData: data, child: const PremiumPage()),
  };

  @override
  List<RouteConfig> get routes => [
        RouteConfig('Home', path: '/'),
        RouteConfig(PremiumRoute.name, path: 'premium'),
      ];
}

/// [kyb] : le dossier KYB du compte ; `null` = aucun dossier. [loading] : le dossier n'est pas encore lu.
Future<void> _pumpBilling(WidgetTester tester, {bool premium = false, KybStatus? kyb, bool loading = false}) async {
  final router = _TestRouter();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      isPremiumProvider.overrideWithValue(premium),
      kybDossierProvider.overrideWith((_) => loading ? StreamController<KybDossier?>().stream : Stream.value(kyb == null ? null : KybDossier(status: kyb))),
    ],
    child: MaterialApp.router(routerDelegate: router.delegate(), routeInformationParser: router.defaultRouteParser(), builder: EasyLoading.init()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFr);

  testWidgets('« Abonnement & Paiement » : Abonnement puis Vérification KYB (p-098), pastille « Premium » seulement pour un compte Premium', (tester) async {
    await _pumpBilling(tester, premium: true);

    expect(find.text('Abonnement & Paiement'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    final ys = ['Abonnement', 'Vérification KYB'].map((t) => tester.getCenter(find.text(t)).dy).toList();
    expect(ys, orderedEquals([...ys]..sort()));
  });

  testWidgets('« Moyens de paiement », « KYB / IBAN » et la pastille « En validation » ont disparu', (tester) async {
    await _pumpBilling(tester, kyb: KybStatus.approved);

    expect(find.text('Moyens de paiement'), findsNothing);
    expect(find.text('KYB / IBAN'), findsNothing);
    expect(find.text('En validation'), findsNothing);
  });

  testWidgets('compte gratuit : « Abonnement » sans pastille « Premium »', (tester) async {
    await _pumpBilling(tester);

    expect(find.text('Abonnement'), findsOneWidget);
    expect(find.text('Premium'), findsNothing);
  });

  testWidgets('dossier APPROVED : « Vérification KYB » porte la pastille « Validé »', (tester) async {
    await _pumpBilling(tester, kyb: KybStatus.approved);

    expect(find.text('Vérification KYB'), findsOneWidget);
    expect(find.text('Validé'), findsOneWidget);
  });

  for (final (name, status, loading) in <(String, KybStatus?, bool)>[
    ('aucun dossier', null, false),
    ('PENDING', KybStatus.pending, false),
    ('REJECTED', KybStatus.rejected, false),
    ('dossier pas encore lu', null, true),
  ]) {
    testWidgets('$name : « Vérification KYB » sans pastille', (tester) async {
      await _pumpBilling(tester, kyb: status, loading: loading);

      expect(find.text('Vérification KYB'), findsOneWidget);
      expect(find.text('Validé'), findsNothing);
    });
  }

  testWidgets('« Vérification KYB » n’a aucune action', (tester) async {
    await _pumpBilling(tester, kyb: KybStatus.approved);
    await tester.tap(find.text('Vérification KYB'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsBillingSection), findsOneWidget);
    expect(find.byType(PremiumPage), findsNothing);
  });

  testWidgets('« Abonnement » ouvre p-097', (tester) async {
    await _pumpBilling(tester);
    await tester.tap(find.text('Abonnement'));
    await tester.pumpAndSettle();

    expect(find.byType(PremiumPage), findsOneWidget);
  });

  // La config appelle FirebaseAuth à la construction (isSocialLogin) : pas de mock disponible, on garde la source.
  test('Paramètres : plus de cellule « Déconnexion » ni « Supprimer mon compte » (elles restent dans le menu ⋯)', () {
    final src = File('lib/config/settings.config.dart').readAsStringSync();
    expect(src, isNot(contains('tag: "logout"')));
    expect(src, isNot(contains('tag: "delete-account"')));
  });
}
