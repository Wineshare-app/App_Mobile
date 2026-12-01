import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/view/widget/explore_cards.dart';

/// Cartes d'Explorer à 390 dp, texte agrandi : aucun débordement.
/// Carrousels : 145,8 de large, hauteurs 252,1 et 166,2 (recette du 24/09, 1,4 px par le bas).
void main() {
  const width = 145.8;

  Future<void> pumpCard(WidgetTester tester, Widget card, {required double height, required double textScale}) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: const Size(390, 800), textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: Align(alignment: Alignment.topLeft, child: SizedBox(width: width, height: height, child: card))),
      ),
    ));
    await tester.pump();
  }

  const establishment = EstablishmentModel(
    id: 'le-barav',
    name: 'Le Barav, bar à vins et cave du Haut-Marais',
    rating: 4.2,
    reviewsCount: 87,
    description: 'Bar à vins nature et cave du Haut-Marais, planches, fromages affinés et une terrasse ensoleillée toute la journée.',
    images: ['https://example.test/barav.jpg'],
    visible: true,
  );
  const thumbs = ['https://example.test/m.jpg', 'https://example.test/s.jpg'];

  const post = PostModel(
    id: 'p1',
    authorId: 'anna',
    establishmentId: 'le-barav',
    author: PostAuthor(id: 'anna', firstname: 'Anna'),
    establishment: PostEstablishment(id: 'le-barav', name: 'Le Barav'),
    rating: 4,
    description: 'Très belle dégustation au Barav, un Margaux 2018 tout en finesse et une équipe aux petits soins.',
    media: [PostMedia(type: PostMediaType.photo, url: 'https://example.test/p.jpg')],
  );

  // ---- Carte établissement des résultats (maquettes « Etablissement recherche », 333 × 120)

  const barav = EstablishmentModel(
    id: 'le-barav',
    name: 'Le Barav',
    partner: true,
    premium: true,
    rating: 3,
    reviewsCount: 87,
    city: 'Paris 3e',
    tags: ['Tranquille', 'Petite restauration', 'Terrasse'],
    images: ['https://example.test/barav.jpg'],
    visible: true,
  );
  const cave = EstablishmentModel(id: 'la-cave-d-or', name: "La Cave d'Or", rating: 5, city: 'Paris 11e', tags: ['Dégustation', 'Vins au verre'], premium: true, visible: true);

  /// Carte des résultats : 390 dp moins les marges de 21.
  Future<void> pumpResult(WidgetTester tester, EstablishmentModel e, {required double textScale, bool showTags = true, String typeLabel = ''}) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: const Size(390, 800), textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: Align(
              alignment: Alignment.topCenter,
              child: ExploreEstablishmentCard(establishment: e, meta: '1,2 km · ${e.city}', partnerLabel: 'Partenaire', typeLabel: typeLabel, showTags: showTags),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
  }

  for (final scale in const [1.0, 1.15]) {
    testWidgets('établissement partenaire, 2 tags longs, texte ×$scale : une seule rangée, badge, aucun débordement', (tester) async {
      await pumpResult(tester, barav, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byType(WsPartnerBadge), findsOneWidget);
      // Deux pastilles au plus, sur la même ligne ; la 3e n'est jamais affichée.
      expect(tester.getTopLeft(find.text('Tranquille')).dy, tester.getTopLeft(find.text('Petite restauration')).dy);
      expect(find.text('Terrasse'), findsNothing);
    });

    testWidgets('établissement non partenaire, texte ×$scale : pas de badge, aucun débordement', (tester) async {
      await pumpResult(tester, cave, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byType(WsPartnerBadge), findsNothing);
      expect(tester.getTopLeft(find.text('Dégustation')).dy, tester.getTopLeft(find.text('Vins au verre')).dy);
    });
  }

  testWidgets('le type en 1re pastille, puis le 1er tag, sur une rangée (maquette « Bar à vin · Tranquille »)', (tester) async {
    await pumpResult(tester, barav, textScale: 1.15, typeLabel: 'Bar à vin');
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Bar à vin')).dy, tester.getTopLeft(find.text('Tranquille')).dy);
    expect(tester.getTopLeft(find.text('Bar à vin')).dx, lessThan(tester.getTopLeft(find.text('Tranquille')).dx));
    expect(find.text('Petite restauration'), findsNothing);
  });

  testWidgets('un tag identique au type n’est pas répété', (tester) async {
    const doublon = EstablishmentModel(id: 'x', name: 'Cave', city: 'Paris 11e', tags: ['Caviste', 'Dégustation'], premium: true, visible: true);
    await pumpResult(tester, doublon, textScale: 1.0, typeLabel: 'Caviste');
    expect(find.text('Caviste'), findsOneWidget);
    expect(find.text('Dégustation'), findsOneWidget);
  });

  testWidgets('non Premium : les tags ne s’affichent pas, le type reste', (tester) async {
    await pumpResult(tester, barav.copyWith(premium: false), textScale: 1.0, typeLabel: 'Bar à vin');
    expect(tester.takeException(), isNull);
    expect(find.text('Bar à vin'), findsOneWidget);
    expect(find.text('Tranquille'), findsNothing);
    expect(find.byType(WsPartnerBadge), findsOneWidget, reason: 'le badge Partenaire reste');
  });

  testWidgets('non Premium sans type connu : aucune pastille', (tester) async {
    await pumpResult(tester, barav.copyWith(premium: false), textScale: 1.0);
    expect(tester.takeException(), isNull);
    expect(find.text('Tranquille'), findsNothing);
    expect(find.text('Petite restauration'), findsNothing);
  });

  testWidgets('carte compacte : la vignette donne la hauteur (maquette 120 ; ici 12 + 96 + 12 + bordure 2 × 1)', (tester) async {
    await pumpResult(tester, barav, textScale: 1.0);
    expect(tester.getSize(find.byType(ExploreEstablishmentCard)).height, 122);
  });

  testWidgets('variante de la carte géographique : même mise en page, sans tags', (tester) async {
    await pumpResult(tester, barav, textScale: 1.15, showTags: false);
    expect(tester.takeException(), isNull);
    expect(find.text('Tranquille'), findsNothing);
    expect(find.byType(WsPartnerBadge), findsOneWidget);
  });

  // ---- Cartes des carrousels

  for (final scale in const [1.0, 1.15]) {
    testWidgets('adresse incontournable avec vignettes, texte ×$scale : aucun débordement', (tester) async {
      await pumpCard(tester, const ExplorePlaceCard(establishment: establishment, thumbs: thumbs), height: 252.1, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.text(establishment.name), findsOneWidget);
    });

    testWidgets('dégustation sur deux lignes, texte ×$scale : aucun débordement', (tester) async {
      await pumpCard(tester, const ExploreTastingCard(post: post), height: 166.2, textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}
