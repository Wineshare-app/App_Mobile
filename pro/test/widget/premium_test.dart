import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart' show EstablishmentModel, WsGlyphs;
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
// Doublure du lanceur d'URL : `url_launcher` ne s'appuie sur aucun canal à intercepter autrement.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show myEstablishmentProvider;
import 'package:wineshare_pro/provider/founder_provider.dart';
import 'package:wineshare_pro/provider/notification_provider.dart' show myUidProvider;
import 'package:wineshare_pro/provider/premium_provider.dart';
import 'package:wineshare_pro/repository/premium_gateway.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/premium_page.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';

import '../support/fake_founder_repository.dart';
import '../support/fake_premium_gateway.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// Routeur minimal (sans les guards de l'app) : [home] à la racine, p-097 et une page légale factice au-dessus.
class _TestRouter extends RootStackRouter {
  final Widget home;
  _TestRouter(this.home);

  @override
  late final Map<String, PageFactory> pagesMap = {
    'Home': (data) => MaterialPageX<dynamic>(routeData: data, child: Scaffold(body: home)),
    PremiumRoute.name: (data) => MaterialPageX<dynamic>(routeData: data, child: const PremiumPage()),
    'Legal': (data) => MaterialPageX<dynamic>(routeData: data, child: Scaffold(body: Text('légal ${data.pathParams.getString('info')}'))),
  };

  @override
  List<RouteConfig> get routes => [
        RouteConfig('Home', path: '/'),
        RouteConfig(PremiumRoute.name, path: 'premium'),
        RouteConfig('Legal', path: 'legal-information/:info'), // chemins racine sans « / », comme app_router.dart
      ];
}

/// [gateway] : par défaut, un build sans clé RevenueCat (SDK éteint). [fichePremium] : la fiche du propriétaire est
/// Premium. Fondateur : [ficheFounder] = le serveur a déjà posé `founder` à l'ouverture ; [founderRepo], pour changer ce
/// statut EN DIRECT pendant que la page est ouverte (prime sur [ficheFounder] et [founders]). Formule Fondateur :
/// [founders] fiches fondateur déjà comptées (`null` = le comptage échoue), [now] la date du jour.
Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  PremiumGateway? gateway,
  bool fichePremium = false,
  bool ficheFounder = false,
  FakeFounderRepository? founderRepo,
  int? founders = 10,
  DateTime? now,
}) async {
  final router = _TestRouter(home);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      premiumGatewayProvider.overrideWithValue(gateway ?? FakePremiumGateway(available: false)),
      myEstablishmentProvider.overrideWith((_) => EstablishmentModel(id: 'le-barav', name: 'Le Barav', premium: fichePremium)),
      myUidProvider.overrideWithValue('pro-1'),
      founderRepositoryProvider.overrideWithValue(founderRepo ?? FakeFounderRepository(founders, isFounder: ficheFounder)),
      founderClockProvider.overrideWithValue(() => now ?? DateTime(2026, 11, 15)),
    ],
    child: MaterialApp.router(routerDelegate: router.delegate(), routeInformationParser: router.defaultRouteParser(), builder: EasyLoading.init()),
  ));
  await tester.pumpAndSettle();
}

/// Un bouton qui ouvre p-097, comme les Paramètres.
final _opener = Builder(builder: (ctx) => TextButton(onPressed: () => openPremium(ctx), child: const Text('ouvrir')));

Future<void> _openPremium(
  WidgetTester tester, {
  PremiumGateway? gateway,
  bool fichePremium = false,
  bool ficheFounder = false,
  FakeFounderRepository? founderRepo,
  int? founders = 10,
  DateTime? now,
}) async {
  await _pump(tester, _opener, gateway: gateway, fichePremium: fichePremium, ficheFounder: ficheFounder, founderRepo: founderRepo, founders: founders, now: now);
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

/// Laisse partir le toast d'EasyLoading (minuteur de 2 s lancé à la fin de l'animation d'entrée).
Future<void> _flushToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

class _FakeLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  final launched = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return true;
  }
}

void main() {
  setUpAll(_loadFr);

  testWidgets('p-097 : titre, offre, avantages, boutons et mentions', (tester) async {
    await _openPremium(tester);

    for (final text in [
      'Passez à l’offre Premium',
      'WineShare Premium',
      'Boostez la visibilité de votre établissement.',
      'PREMIUM',
      'Profil établissement complet : photos, horaires, carte des vins',
      'Événements et dégustations illimités, visibles par les amateurs autour de vous',
      'Promotions illimitées : offres, soirées, happy hours',
      'Présence sur la carte et dans la recherche',
      'Les publications des amateurs chez vous affichées sur votre profil',
      'Statistiques complètes : vues du profil, clics vers l’itinéraire et le téléphone, publications des amateurs chez vous',
      'Abonnement indisponible pour le moment.',
      'Restaurer un abonnement',
      'Mentions légales',
      'Politique de confidentialité',
      'CGVU',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('débités sur votre compte store'), findsOneWidget);
    // Aucune limite n'existe sur les modifications de profil : la ligne a disparu.
    expect(find.text('Modifications de profil illimitées'), findsNothing);
    // Sans formule du store : aucun prix, aucun bouton d'achat.
    expect(find.textContaining('€'), findsNothing);
    expect(find.text('Souscrire'), findsNothing);
    expect(find.text('Bientôt disponible'), findsNothing);
  });

  testWidgets('sur iOS, la mention nomme le compte Apple', (tester) async {
    await _openPremium(tester);

    expect(find.textContaining('débités sur votre compte Apple'), findsOneWidget);
    expect(find.textContaining('compte store'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('sans clé RevenueCat, « Restaurer » annonce l’indisponibilité, la page reste ouverte', (tester) async {
    await _openPremium(tester);
    await tester.ensureVisible(find.text('Restaurer un abonnement'));
    await tester.tap(find.text('Restaurer un abonnement'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Abonnement indisponible pour le moment.'), findsNWidgets(2)); // la page et le toast
    expect(find.text('Réessayer'), findsNothing);
    expect(find.byType(PremiumPage), findsOneWidget);
    await _flushToast(tester);
  });

  group('avec RevenueCat configuré', () {
    testWidgets('le prix affiché est celui du store, jamais un montant écrit dans l’app', (tester) async {
      await _openPremium(tester, gateway: FakePremiumGateway(storePlans: const [PremiumPlan(PremiumPlanKind.monthly, '47,99 €')]));

      expect(find.text('47,99 €'), findsOneWidget);
      expect(find.text('/ mois'), findsOneWidget);
      expect(find.text('Sans engagement'), findsOneWidget);
      // Le HT de la grille reste en petit, sous le montant débité.
      expect(find.text('39 € HT / mois'), findsOneWidget);
      expect(tester.widget<Text>(find.text('39 € HT / mois')).style!.fontSize, lessThan(tester.widget<Text>(find.text('47,99 €')).style!.fontSize!));
    });

    testWidgets('le store ne propose rien : « Réessayer » relit les formules', (tester) async {
      final gateway = FakePremiumGateway(storePlans: const []);
      await _openPremium(tester, gateway: gateway);

      expect(find.text('Abonnement indisponible pour le moment.'), findsOneWidget);
      expect(find.textContaining('€'), findsNothing);
      gateway.storePlans = const [PremiumPlan(PremiumPlanKind.monthly, '46,80 €')];
      await tester.ensureVisible(find.text('Réessayer'));
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('46,80 €'), findsOneWidget);
      expect(find.text('Souscrire'), findsOneWidget);
    });

    testWidgets('« Souscrire » lance l’achat puis la page passe à « Vous êtes abonné Premium »', (tester) async {
      final gateway = FakePremiumGateway();
      await _openPremium(tester, gateway: gateway);
      await tester.ensureVisible(find.text('Souscrire'));
      await tester.tap(find.text('Souscrire'));
      await tester.pumpAndSettle();

      expect(gateway.calls, ['purchase:monthly']);
      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
      expect(find.text('Souscrire'), findsNothing);
      expect(find.text('Restaurer un abonnement'), findsOneWidget);
      expect(find.text('Gérer mon abonnement'), findsOneWidget);
    });

    testWidgets('achat annulé par l’utilisateur : silencieux, « Souscrire » reste proposé', (tester) async {
      final gateway = FakePremiumGateway()..purchased = false;
      await _openPremium(tester, gateway: gateway);
      await tester.ensureVisible(find.text('Souscrire'));
      await tester.tap(find.text('Souscrire'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(gateway.calls, ['purchase:monthly']);
      expect(find.text('Une erreur est survenue, veuillez recommencer.'), findsNothing);
      expect(find.text('Bientôt disponible'), findsNothing);
      expect(find.text('Souscrire'), findsOneWidget);
      expect(find.text('Vous êtes abonné Premium'), findsNothing);
      await _flushToast(tester);
    });

    testWidgets('achat en erreur : toast d’erreur, la page reste utilisable', (tester) async {
      final gateway = FakePremiumGateway()..purchaseError = StateError('store injoignable');
      await _openPremium(tester, gateway: gateway);
      await tester.ensureVisible(find.text('Souscrire'));
      await tester.tap(find.text('Souscrire'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Une erreur est survenue, veuillez recommencer.'), findsOneWidget);
      expect(find.text('Souscrire'), findsOneWidget);
      expect(find.text('Vous êtes abonné Premium'), findsNothing);
      await _flushToast(tester);
    });

    testWidgets('achat en cours : « Restaurer » est verrouillé', (tester) async {
      final gateway = FakePremiumGateway()..purchaseGate = Completer<void>();
      // Écran haut : les deux boutons sont visibles en même temps, sans défilement.
      await tester.binding.setSurfaceSize(const Size(420, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _openPremium(tester, gateway: gateway);
      await tester.tap(find.text('Souscrire'));
      await tester.pump();

      // « Restaurer » est grisé et inerte tant que l'achat n'est pas revenu.
      await tester.tap(find.text('Restaurer un abonnement'));
      await tester.pump();
      expect(gateway.calls, ['purchase:monthly']);

      gateway.purchaseGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
    });

    testWidgets('« Restaurer un abonnement » avec un abonnement actif : la page passe à « Vous êtes abonné Premium »', (tester) async {
      final gateway = FakePremiumGateway()..restored = const PremiumInfo(active: true);
      await _openPremium(tester, gateway: gateway);
      await tester.ensureVisible(find.text('Restaurer un abonnement'));
      await tester.tap(find.text('Restaurer un abonnement'));
      await tester.pumpAndSettle();

      expect(gateway.calls, ['restore']);
      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
    });

    testWidgets('« Restaurer un abonnement » sans rien à restaurer : toast, la page reste ouverte', (tester) async {
      final gateway = FakePremiumGateway();
      await _openPremium(tester, gateway: gateway);
      await tester.ensureVisible(find.text('Restaurer un abonnement'));
      await tester.tap(find.text('Restaurer un abonnement'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Aucun abonnement à restaurer'), findsOneWidget);
      expect(find.text('Souscrire'), findsOneWidget);
      await _flushToast(tester);
    });

    testWidgets('restauration en erreur : toast d’erreur', (tester) async {
      final gateway = _RestoreFails();
      await _openPremium(tester, gateway: gateway);
      await tester.ensureVisible(find.text('Restaurer un abonnement'));
      await tester.tap(find.text('Restaurer un abonnement'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Une erreur est survenue, veuillez recommencer.'), findsOneWidget);
      await _flushToast(tester);
    });
  });

  group('trois formules', () {
    const founder = PremiumPlan(PremiumPlanKind.founder, '34,80 €');
    const monthly = PremiumPlan(PremiumPlanKind.monthly, '46,80 €');
    const annual = PremiumPlan(PremiumPlanKind.annual, '468,00 €');
    const all = [founder, monthly, annual];

    /// Écran haut : les trois cartes tiennent sans défilement.
    Future<void> tall(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 3200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }

    Future<void> open(
      WidgetTester tester,
      List<PremiumPlan> plans, {
      bool ficheFounder = false,
      FakeFounderRepository? founderRepo,
      int? founders = 10,
      DateTime? now,
      FakePremiumGateway? gateway,
    }) async {
      await tall(tester);
      await _openPremium(tester, gateway: gateway ?? FakePremiumGateway(storePlans: plans), ficheFounder: ficheFounder, founderRepo: founderRepo, founders: founders, now: now);
    }

    testWidgets('Fondateur d’abord, puis Premium mensuel, puis Premium annuel, chacune avec ses textes', (tester) async {
      await open(tester, all);

      for (final text in [
        'Places limitées',
        'Fondateur',
        'Pour les 50 premiers établissements, jusqu’au 31 décembre 2026',
        '34,80 €',
        '29 € HT / mois',
        'Tarif garanti pendant 12 mois payés',
        'Badge « Établissement fondateur » à vie sur votre profil',
        'Mise en avant au lancement de l’application',
        'Prix garanti 12 mois payés, sans engagement',
        'Devenir fondateur',
        'Tout WineShare, mois par mois',
        '46,80 €',
        'Sans engagement',
        'Tout WineShare, au meilleur prix',
        '2 mois offerts',
        '468,00 €',
        '/ an',
        '390 € HT / an, soit 32,50 € HT par mois',
        '39 € HT / mois',
        '2 mois offerts, un seul paiement par an',
        'Choisir l’annuel',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // Commun au Fondateur et au Premium mensuel.
      expect(find.text('/ mois'), findsNWidgets(2));
      expect(find.text('Toute l’offre Standard, en illimité'), findsNWidgets(2));
      // Les six avantages de la grille décrivent l'offre Premium : ils sont dans la carte mensuelle.
      expect(find.text('Présence sur la carte et dans la recherche'), findsOneWidget);

      final ys = [for (final t in ['Fondateur', 'Tout WineShare, mois par mois', 'Tout WineShare, au meilleur prix']) tester.getTopLeft(find.text(t)).dy];
      expect(ys, orderedEquals([...ys]..sort()));
    });

    testWidgets('une formule absente de l’offre n’a pas de carte', (tester) async {
      await open(tester, [monthly]);

      expect(find.text('Souscrire'), findsOneWidget);
      expect(find.text('Choisir l’annuel'), findsNothing);
      expect(find.text('Devenir fondateur'), findsNothing);
      expect(find.text('Places limitées'), findsNothing);
    });

    group('essai gratuit : seulement si le produit du store le déclare', () {
      testWidgets('aucun essai déclaré : aucune ligne d’essai, le bouton devient « Souscrire »', (tester) async {
        await open(tester, all);

        expect(find.textContaining('d’essai gratuit'), findsNothing);
        expect(find.textContaining('offerts, puis'), findsNothing);
        expect(find.text('Commencer l’essai'), findsNothing);
        expect(find.text('Souscrire'), findsOneWidget);
      });

      testWidgets('essai déclaré : lignes d’essai, durées du produit, bouton « Commencer l’essai »', (tester) async {
        await open(tester, const [
          PremiumPlan(PremiumPlanKind.founder, '34,80 €', trial: PremiumTrial(PremiumTrialUnit.month, 3)),
          PremiumPlan(PremiumPlanKind.monthly, '46,80 €', trial: PremiumTrial(PremiumTrialUnit.day, 30)),
          PremiumPlan(PremiumPlanKind.annual, '468,00 €', trial: PremiumTrial(PremiumTrialUnit.day, 30)),
        ]);

        expect(find.text('3 mois offerts, puis'), findsOneWidget);
        expect(find.text('30 jours d’essai gratuit, puis'), findsOneWidget); // ligne de la carte mensuelle
        expect(find.text('30 jours d’essai gratuit'), findsOneWidget); // dernière ligne de la liste annuelle
        expect(find.text('Commencer l’essai'), findsOneWidget);
        expect(find.text('Souscrire'), findsNothing);
        // Le Fondateur et l'annuel gardent leur bouton.
        expect(find.text('Devenir fondateur'), findsOneWidget);
        expect(find.text('Choisir l’annuel'), findsOneWidget);
      });

      for (final (unit, count, trial, free) in [
        (PremiumTrialUnit.day, 1, '1 jour d’essai gratuit, puis', '1 jour offert, puis'),
        (PremiumTrialUnit.day, 7, '7 jours d’essai gratuit, puis', '7 jours offerts, puis'),
        (PremiumTrialUnit.week, 1, '1 semaine d’essai gratuit, puis', '1 semaine offerte, puis'),
        (PremiumTrialUnit.week, 2, '2 semaines d’essai gratuit, puis', '2 semaines offertes, puis'),
        (PremiumTrialUnit.month, 1, '1 mois d’essai gratuit, puis', '1 mois offert, puis'),
        (PremiumTrialUnit.month, 3, '3 mois d’essai gratuit, puis', '3 mois offerts, puis'),
        (PremiumTrialUnit.year, 1, '1 an d’essai gratuit, puis', '1 an offert, puis'),
        (PremiumTrialUnit.year, 2, '2 ans d’essai gratuit, puis', '2 ans offerts, puis'),
      ]) {
        testWidgets('durée dérivée du produit : $count ${unit.name}', (tester) async {
          await open(tester, [
            PremiumPlan(PremiumPlanKind.founder, '34,80 €', trial: PremiumTrial(unit, count)),
            PremiumPlan(PremiumPlanKind.monthly, '46,80 €', trial: PremiumTrial(unit, count)),
          ]);

          expect(find.text(trial), findsOneWidget);
          expect(find.text(free), findsOneWidget);
        });
      }
    });

    group('formule Fondateur', () {
      testWidgets('toutes les conditions réunies (2026-12-31 inclus, 49 fondateurs) : carte affichée', (tester) async {
        await open(tester, all, founders: 49, now: DateTime(2026, 12, 31, 23, 59));

        expect(find.text('Devenir fondateur'), findsOneWidget);
      });

      testWidgets('package absent de l’offre : pas de carte, et le comptage n’est pas demandé', (tester) async {
        await open(tester, [monthly, annual], founders: null);

        expect(find.text('Devenir fondateur'), findsNothing);
        expect(find.text('Souscrire'), findsOneWidget);
      });

      testWidgets('50 fondateurs : pas de carte', (tester) async {
        await open(tester, all, founders: 50);

        expect(find.text('Devenir fondateur'), findsNothing);
        expect(find.text('Choisir l’annuel'), findsOneWidget);
      });

      testWidgets('à partir du 1er janvier 2027 : pas de carte', (tester) async {
        await open(tester, all, now: DateTime(2027, 1, 1));

        expect(find.text('Devenir fondateur'), findsNothing);
      });

      testWidgets('compte déjà fondateur : pas de carte', (tester) async {
        await open(tester, all, ficheFounder: true);

        expect(find.text('Devenir fondateur'), findsNothing);
        expect(find.text('Choisir l’annuel'), findsOneWidget);
      });

      testWidgets('le compte devient fondateur page ouverte : la carte disparaît sans recharger', (tester) async {
        final server = FakeFounderRepository(10);
        await open(tester, all, founderRepo: server);
        expect(find.text('Devenir fondateur'), findsOneWidget);

        server.setFounder(true);
        await tester.pumpAndSettle();

        expect(find.text('Devenir fondateur'), findsNothing);
        expect(find.text('Choisir l’annuel'), findsOneWidget);
      });

      testWidgets('comptage en échec : pas de carte (échec fermé), les autres formules restent', (tester) async {
        await open(tester, all, founders: null);

        expect(find.text('Devenir fondateur'), findsNothing);
        expect(find.text('Souscrire'), findsOneWidget);
        expect(find.text('Choisir l’annuel'), findsOneWidget);
      });
    });

    for (final (button, kind) in [('Devenir fondateur', 'founder'), ('Souscrire', 'monthly'), ('Choisir l’annuel', 'annual')]) {
      testWidgets('« $button » achète le package $kind, puis la page passe à « Vous êtes abonné Premium »', (tester) async {
        final gateway = FakePremiumGateway(storePlans: all);
        await open(tester, all, gateway: gateway);
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        expect(gateway.calls, ['purchase:$kind']);
        expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
        expect(find.text('Devenir fondateur'), findsNothing);
        expect(find.text('Choisir l’annuel'), findsNothing);
      });
    }

    testWidgets('« Devenir fondateur » : le webhook pose founder après l’achat, le badge apparaît sans relancer l’app', (tester) async {
      final server = FakeFounderRepository(10);
      final gateway = FakePremiumGateway(storePlans: all);
      await open(tester, all, gateway: gateway, founderRepo: server);
      expect(find.text('Établissement fondateur'), findsNothing);

      await tester.tap(find.text('Devenir fondateur'));
      await tester.pumpAndSettle();
      server.setFounder(true); // le serveur écrit founder: true 2 s après l'achat
      await tester.pumpAndSettle();

      expect(gateway.calls, ['purchase:founder']);
      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
      expect(find.text('Établissement fondateur'), findsOneWidget);
    });

    testWidgets('achat en cours : tous les boutons sont verrouillés, « Restaurer » reste proposé', (tester) async {
      final gateway = FakePremiumGateway(storePlans: all)..purchaseGate = Completer<void>();
      await open(tester, all, gateway: gateway);
      expect(find.text('Restaurer un abonnement'), findsOneWidget);
      await tester.tap(find.text('Souscrire'));
      await tester.pump();

      await tester.tap(find.text('Choisir l’annuel'));
      await tester.tap(find.text('Devenir fondateur'));
      await tester.tap(find.text('Restaurer un abonnement'));
      await tester.pump();
      expect(gateway.calls, ['purchase:monthly']);

      gateway.purchaseGate!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('badge « Établissement fondateur »', () {
    testWidgets('compte abonné et fondateur : badge affiché', (tester) async {
      await _openPremium(tester, gateway: FakePremiumGateway(info: const PremiumInfo(active: true)), ficheFounder: true);

      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
      expect(find.text('Établissement fondateur'), findsOneWidget);
    });

    testWidgets('compte abonné non fondateur : pas de badge', (tester) async {
      await _openPremium(tester, gateway: FakePremiumGateway(info: const PremiumInfo(active: true)));

      expect(find.text('Établissement fondateur'), findsNothing);
    });

    testWidgets('abonnement expiré : le badge reste affiché, les formules aussi', (tester) async {
      await _openPremium(tester, gateway: FakePremiumGateway(), ficheFounder: true);

      expect(find.text('Vous êtes abonné Premium'), findsNothing);
      expect(find.text('Établissement fondateur'), findsOneWidget);
      expect(find.text('Souscrire'), findsOneWidget);
    });

    testWidgets('le serveur pose founder page ouverte : le badge apparaît sans recharger, puis disparaît si le statut tombe', (tester) async {
      final server = FakeFounderRepository(10);
      await _openPremium(tester, gateway: FakePremiumGateway(info: const PremiumInfo(active: true)), founderRepo: server);
      expect(find.text('Établissement fondateur'), findsNothing);

      server.setFounder(true);
      await tester.pumpAndSettle();
      expect(find.text('Établissement fondateur'), findsOneWidget);

      server.setFounder(false);
      await tester.pumpAndSettle();
      expect(find.text('Établissement fondateur'), findsNothing);
    });

    testWidgets('flux en erreur : pas de badge, même après un état vrai', (tester) async {
      final server = FakeFounderRepository(10, isFounder: true);
      await _openPremium(tester, gateway: FakePremiumGateway(info: const PremiumInfo(active: true)), founderRepo: server);
      expect(find.text('Établissement fondateur'), findsOneWidget);

      server.failStatus(StateError('Firestore injoignable'));
      await tester.pumpAndSettle();

      expect(find.text('Établissement fondateur'), findsNothing);
    });
  });

  group('compte Premium', () {
    testWidgets('entitlement actif : « Vous êtes abonné Premium », avantages visibles, ni prix ni achat', (tester) async {
      await _openPremium(tester, gateway: FakePremiumGateway(info: const PremiumInfo(active: true, manageUrl: 'https://store.example/manage')));

      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
      expect(find.text('PREMIUM'), findsOneWidget);
      expect(find.text('Profil établissement complet : photos, horaires, carte des vins'), findsOneWidget);
      expect(find.textContaining('€'), findsNothing);
      expect(find.text('Souscrire'), findsNothing);
      expect(find.text('Restaurer un abonnement'), findsOneWidget, reason: 'p-097 : « Restaurer » aussi quand le compte est abonné');
    });

    testWidgets('« Gérer mon abonnement » ouvre la page de gestion du store', (tester) async {
      final launcher = _FakeLauncher();
      final previous = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = launcher;
      addTearDown(() => UrlLauncherPlatform.instance = previous);
      await _openPremium(tester, gateway: FakePremiumGateway(info: const PremiumInfo(active: true, manageUrl: 'https://store.example/manage')));
      await tester.ensureVisible(find.text('Gérer mon abonnement'));
      await tester.tap(find.text('Gérer mon abonnement'));
      await tester.pumpAndSettle();

      expect(launcher.launched, ['https://store.example/manage']);
    });

    testWidgets('sans lien de gestion (Premium lu sur la fiche seulement) : pas de bouton de gestion', (tester) async {
      await _openPremium(tester, gateway: FakePremiumGateway(available: false), fichePremium: true);

      expect(find.text('Vous êtes abonné Premium'), findsOneWidget);
      expect(find.text('Gérer mon abonnement'), findsNothing);
      expect(find.text('Souscrire'), findsNothing);
      expect(find.text('Restaurer un abonnement'), findsOneWidget, reason: 'même sans lien de gestion');
    });
  });

  testWidgets('la croix ferme la page', (tester) async {
    await _openPremium(tester);
    await tester.tap(find.byIcon(WsGlyphs.close));
    await tester.pumpAndSettle();

    expect(find.byType(PremiumPage), findsNothing);
    expect(find.text('ouvrir'), findsOneWidget);
  });

  for (final (label, info) in [('Mentions légales', 'legal-notice'), ('Politique de confidentialité', 'privacy-policy'), ('CGVU', 'cgvu')]) {
    testWidgets('« $label » ouvre la page légale $info des Paramètres', (tester) async {
      await _openPremium(tester);
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.text('légal $info'), findsOneWidget);
    });
  }

  for (final (name, banner) in [('évènements', QuotaBanner.events), ('promotions', QuotaBanner.promotions), ('vins', QuotaBanner.wines)]) {
    testWidgets('bandeau de quota ($name) : « Passez à l’offre Premium » ouvre p-097', (tester) async {
      await _pump(tester, banner());
      await tester.tap(find.textContaining('Passez à l’offre Premium', findRichText: true));
      await tester.pumpAndSettle();

      expect(find.byType(PremiumPage), findsOneWidget);
    });
  }

  testWidgets('« Abonnement requis » : « Voir l’offre Premium » ouvre p-097', (tester) async {
    await _pump(tester, Builder(builder: (ctx) => TextButton(onPressed: () => showPremiumRequired(ctx, events: true), child: const Text('quota'))));
    await tester.tap(find.text('quota'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir l’offre Premium'));
    await tester.pumpAndSettle();

    expect(find.text('Abonnement requis'), findsNothing);
    expect(find.byType(PremiumPage), findsOneWidget);
  });
}

class _RestoreFails extends FakePremiumGateway {
  @override
  Future<PremiumInfo> restore() async => throw StateError('store injoignable');
}
