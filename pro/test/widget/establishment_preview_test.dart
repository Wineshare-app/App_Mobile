import 'dart:convert';
import 'dart:io';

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
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/provider/founder_provider.dart';
import 'package:wineshare_pro/provider/notification_provider.dart' show myUidProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_preview_page.dart';

import '../support/fake_founder_repository.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// Les 7 jours ouverts de 00:00 à 24:00 : `openUntilLabel` rend alors une valeur quelle que soit
/// l'heure d'exécution du test. (Le libellé vaut « 0h » — dette connue sur une fermeture à
/// minuit ; ce que ce test vérifie, c'est que la LIGNE s'affiche, pas son formatage.)
const _alwaysOpen = <String, dynamic>{
  'mon': {'closed': false, 'open': 0, 'close': 1440},
  'tue': {'closed': false, 'open': 0, 'close': 1440},
  'wed': {'closed': false, 'open': 0, 'close': 1440},
  'thu': {'closed': false, 'open': 0, 'close': 1440},
  'fri': {'closed': false, 'open': 0, 'close': 1440},
  'sat': {'closed': false, 'open': 0, 'close': 1440},
  'sun': {'closed': false, 'open': 0, 'close': 1440},
};

/// Le Barav tel qu'il est en base, hors les champs que chaque test fait varier.
/// `images` reste vide : une URL déclencherait un vrai chargement réseau dans l'en-tête.
EstablishmentModel _fiche({
  bool partner = false,
  bool founder = false,
  int reviewsCount = 0,
  double rating = 0,
  Map<String, dynamic> openingHours = const {},
  List<String> tags = const ['Tranquille', 'Vins nature'],
  String description = '',
}) =>
    EstablishmentModel(
      id: 'le-barav',
      name: 'Le Barav',
      address: '6 rue Charles-François Dupuis, Paris 3e',
      city: 'Paris 3e',
      partner: partner,
      founder: founder,
      rating: rating,
      reviewsCount: reviewsCount,
      openingHours: openingHours,
      tags: tags,
      description: description,
    );

/// Promotion dont le statut ne dépend pas de la date d'exécution.
ProPromotion _promo({required bool expired}) => ProPromotion(
      id: 'p1',
      title: '-30% sur les vins nature',
      discountType: PromoDiscountType.percent,
      discountValue: 30,
      validUntil: expired ? DateTime(2000) : DateTime(2999),
    );

/// [n] entrées de carte du Barav, écrites dans le désordre : l'aperçu doit suivre `rank`.
Future<FakeFirebaseFirestore> _wineList(int n) async {
  final db = FakeFirebaseFirestore();
  for (var i = n - 1; i >= 0; i--) {
    await db.collection(FsCollections.establishments).doc('le-barav').collection('wineList').add({'name': 'Château Margaux $i', 'bottlePrice': 12, 'rank': i});
  }
  return db;
}

Widget _host({
  EstablishmentModel? establishment,
  List<ProPromotion> promotions = const [],
  FakeFirebaseFirestore? wineList,
  List<PostModel> reviews = const [],
  Widget? home,
  bool premium = false,
  FakeFounderRepository? founderRepo,
}) =>
    ProviderScope(
      overrides: [
        myEstablishmentProvider.overrideWith((_) => establishment ?? _fiche()),
        myUidProvider.overrideWithValue('pro-1'),
        founderRepositoryProvider.overrideWithValue(founderRepo ?? FakeFounderRepository(0)),
        isPremiumProvider.overrideWithValue(premium),
        myPromotionsProvider.overrideWith((_) => promotions),
        wineListRepositoryProvider.overrideWithValue(WineListRepository(wineList ?? FakeFirebaseFirestore())),
        myReviewsProvider.overrideWith((_) => reviews),
      ],
      child: MaterialApp(home: home ?? const EstablishmentPreviewPage()),
    );

/// Deux pompes : la première monte l'écran, la seconde laisse les `FutureProvider` se résoudre.
Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.pumpWidget(host);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// `true` si [icon] est sous un `IgnorePointer` actif — c'est ce qui rend un bouton inerte.
bool _inert(WidgetTester tester, Finder icon) => tester
    .widgetList<IgnorePointer>(find.ancestor(of: icon, matching: find.byType(IgnorePointer)))
    .any((w) => w.ignoring);

void main() {
  setUpAll(_loadFr);

  testWidgets('le bandeau vert est toujours là', (tester) async {
    await _pump(tester, _host());
    expect(find.text('Aperçu — vue côté client'), findsOneWidget);
    expect(find.text('Le Barav'), findsOneWidget);
  });

  group('tags', () {
    testWidgets('compte Premium : les tags de la fiche sont montrés', (tester) async {
      await _pump(tester, _host(premium: true));
      expect(find.text('Tranquille'), findsOneWidget);
      expect(find.text('Vins nature'), findsOneWidget);
    });

    testWidgets('non-abonné : les tags sont masqués, comme sur la fiche client', (tester) async {
      await _pump(tester, _host());
      expect(find.text('Tranquille'), findsNothing);
      expect(find.text('Vins nature'), findsNothing);
    });
  });

  group('badge « Partenaire »', () {
    testWidgets('masqué si partner == false', (tester) async {
      await _pump(tester, _host(establishment: _fiche()));
      expect(find.byType(WsPartnerBadge), findsNothing);
    });

    testWidgets('affiché si partner == true', (tester) async {
      await _pump(tester, _host(establishment: _fiche(partner: true)));
      expect(find.byType(WsPartnerBadge), findsOneWidget);
    });
  });

  group('badge « Établissement fondateur »', () {
    // Le statut vient du flux en direct (`isFounderProvider`), pas du champ `founder` de la fiche lue une fois.
    testWidgets('masqué si le compte n\'est pas fondateur', (tester) async {
      await _pump(tester, _host(establishment: _fiche()));
      expect(find.text('Établissement fondateur'), findsNothing);
      expect(find.byType(WsVipPill), findsNothing);
    });

    testWidgets('affiché si le compte est fondateur, sous le nom', (tester) async {
      await _pump(tester, _host(founderRepo: FakeFounderRepository(0, isFounder: true)));
      expect(find.text('Établissement fondateur'), findsOneWidget);
      expect(find.byType(WsVipPill), findsOneWidget);
      expect(tester.getTopLeft(find.text('Établissement fondateur')).dy, greaterThan(tester.getBottomLeft(find.text('Le Barav')).dy));
    });

    testWidgets('le serveur pose founder aperçu ouvert : le badge apparaît sans recharger, puis disparaît si le statut tombe', (tester) async {
      final server = FakeFounderRepository(0);
      await _pump(tester, _host(founderRepo: server));
      expect(find.text('Établissement fondateur'), findsNothing);

      server.setFounder(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Établissement fondateur'), findsOneWidget);

      server.setFounder(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Établissement fondateur'), findsNothing);
    });

    testWidgets('flux en erreur : pas de badge, même après un état vrai', (tester) async {
      final server = FakeFounderRepository(0, isFounder: true);
      await _pump(tester, _host(founderRepo: server));
      expect(find.text('Établissement fondateur'), findsOneWidget);

      server.failStatus(StateError('Firestore injoignable'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Établissement fondateur'), findsNothing);
    });

    testWidgets('le champ founder de la fiche lue une fois ne décide plus du badge', (tester) async {
      await _pump(tester, _host(establishment: _fiche(founder: true)));
      expect(find.text('Établissement fondateur'), findsNothing);
    });

    testWidgets('à vie : reste affiché sans abonnement actif comme avec', (tester) async {
      for (final premium in [false, true]) {
        await _pump(tester, _host(founderRepo: FakeFounderRepository(0, isFounder: true), premium: premium));
        expect(find.text('Établissement fondateur'), findsOneWidget, reason: 'premium: $premium');
      }
    });

    testWidgets('indépendant du badge « Partenaire »', (tester) async {
      await _pump(tester, _host(establishment: _fiche(partner: true), founderRepo: FakeFounderRepository(0, isFounder: true)));
      expect(find.text('Établissement fondateur'), findsOneWidget);
      expect(find.byType(WsPartnerBadge), findsOneWidget);
    });
  });

  group('note', () {
    testWidgets('toute la rangée d\'étoiles est masquée sans avis', (tester) async {
      await _pump(tester, _host(establishment: _fiche(reviewsCount: 0, rating: 0)));
      expect(find.byType(WsStarRating), findsNothing);
      expect(find.textContaining('/5'), findsNothing);
      // L'agrégat de la section « Avis » disparaît avec elle (l'état vide, lui, reste).
      expect(find.text('sur 0 avis'), findsNothing);
    });

    testWidgets('« 4/5 », les étoiles et « 4,2 ⭐ sur 88 avis » avec des avis', (tester) async {
      await _pump(tester, _host(establishment: _fiche(reviewsCount: 88, rating: 4.2)));
      expect(find.text('4/5'), findsOneWidget);
      expect(find.byType(WsStarRating), findsOneWidget);
      expect(find.text('4,2'), findsOneWidget);
      expect(find.text('sur 88 avis'), findsOneWidget);
    });
  });

  group('ligne d\'horaire', () {
    testWidgets('masquée quand le calcul rend null (aucun horaire renseigné)', (tester) async {
      await _pump(tester, _host(establishment: _fiche()));
      expect(find.textContaining('Ouvert jusqu’à'), findsNothing);
      expect(find.byIcon(WsGlyphs.clock), findsNothing);
      // L'adresse, elle, reste — et SANS distance (« · 1,2 km » de la maquette).
      expect(find.text('6 rue Charles-François Dupuis, Paris 3e'), findsOneWidget);
    });

    testWidgets('affichée quand l\'établissement est ouvert', (tester) async {
      await _pump(tester, _host(establishment: _fiche(openingHours: _alwaysOpen)));
      expect(find.textContaining('Ouvert jusqu’à'), findsOneWidget);
    });
  });

  group('bandeau promotion', () {
    testWidgets('masqué si la promotion est expirée', (tester) async {
      await _pump(tester, _host(promotions: [_promo(expired: true)]));
      expect(find.byType(WsPromoCard), findsNothing);
      expect(find.textContaining('-30%'), findsNothing);
    });

    testWidgets('masqué si le compte n\'a aucune promotion', (tester) async {
      await _pump(tester, _host());
      expect(find.byType(WsPromoCard), findsNothing);
    });

    testWidgets('affiché si la promotion est en cours', (tester) async {
      await _pump(tester, _host(promotions: [_promo(expired: false)]));
      expect(find.byType(WsPromoCard), findsOneWidget);
      expect(find.text('-30% sur les vins nature'), findsOneWidget);
    });

    testWidgets('une expirée en tête ne masque pas celle en cours', (tester) async {
      await _pump(tester, _host(promotions: [_promo(expired: true), _promo(expired: false)]));
      expect(find.byType(WsPromoCard), findsOneWidget);
    });
  });

  group('boutons de l\'image', () {
    testWidgets('partage et signalement sont retirés, le retour reste actif', (tester) async {
      await _pump(tester, _host());
      expect(find.byIcon(Iconsax.share), findsNothing);
      expect(find.byIcon(WsGlyphs.flag), findsNothing);
      expect(_inert(tester, find.byKey(const ValueKey(WsIcons.heroBack))), isFalse);
    });

    testWidgets('le retour ferme l\'aperçu', (tester) async {
      await _pump(
        tester,
        _host(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EstablishmentPreviewPage())),
                  child: const Text('ouvrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      expect(find.byType(EstablishmentPreviewPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey(WsIcons.heroBack)));
      await tester.pumpAndSettle();
      expect(find.byType(EstablishmentPreviewPage), findsNothing);
    });
  });

  group('la carte des vins', () {
    testWidgets('sans vin lié : le compteur disparaît et l\'état vide le dit', (tester) async {
      await _pump(tester, _host());
      expect(find.text('La carte des vins'), findsOneWidget);
      expect(find.text('Aucun vin n’est rattaché à votre établissement.'), findsOneWidget);
      expect(find.byType(WsWineRow), findsNothing);
    });

    testWidgets('3 lignes dans l\'ordre de la carte, le compteur porte le total et « Voir les 4 vins » est inerte', (tester) async {
      await _pump(tester, _host(wineList: await _wineList(4)));
      expect(find.byType(WsWineRow), findsNWidgets(3));
      expect(find.text('Château Margaux 0'), findsOneWidget);
      expect(find.text('Château Margaux 3'), findsNothing);
      expect(find.text('3 / 4'), findsOneWidget);
      final button = find.text('Voir les 4 vins');
      expect(button, findsOneWidget);
      expect(tester.widgetList<IgnorePointer>(find.ancestor(of: button, matching: find.byType(IgnorePointer))).any((w) => w.ignoring), isTrue);
    });

    testWidgets('compte Premium, 8 entrées : le client voit toute la carte, le total n\'est plus plafonné', (tester) async {
      await _pump(tester, _host(wineList: await _wineList(8), premium: true));
      expect(find.byType(WsWineRow), findsNWidgets(3));
      expect(find.text('3 / 8'), findsOneWidget);
      expect(find.text('Voir les 8 vins'), findsOneWidget);
    });

    testWidgets('8 entrées : le total est plafonné aux 5 vins visibles côté client', (tester) async {
      await _pump(tester, _host(wineList: await _wineList(8)));
      expect(find.byType(WsWineRow), findsNWidgets(3));
      expect(find.text('3 / 5'), findsOneWidget);
      expect(find.text('Voir les 5 vins'), findsOneWidget);
    });

    group('mention « sous réserve de disponibilité »', () {
      const notice = 'Sélection proposée par l\'établissement, sous réserve de disponibilité.';

      testWidgets('non-abonné avec des vins : la mention est affichée', (tester) async {
        await _pump(tester, _host(wineList: await _wineList(4)));
        expect(find.text(notice), findsOneWidget);
      });

      testWidgets('abonné : pas de mention', (tester) async {
        await _pump(tester, _host(wineList: await _wineList(4), premium: true));
        expect(find.text(notice), findsNothing);
      });

      testWidgets('carte vide : pas de mention', (tester) async {
        await _pump(tester, _host());
        expect(find.text(notice), findsNothing);
      });
    });
  });
}
