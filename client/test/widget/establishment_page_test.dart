import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/view/page/establishment/establishment_page.dart';

/// Même contournement que user_profile_page_test : `userProvider` résout sa config via GetIt,
/// jamais initialisé en test → invité neutre.
UserProvider _guestUserProvider() => UserProvider(fromJson: (json, type) => json);

/// Le Barav du seed, sans `images` (CachedNetworkImage ne doit pas partir en réseau pendant le test).
Future<void> _seed(FakeFirebaseFirestore db, {int wines = 4, int reviews = 2, bool editorial = true, bool partner = false, bool premium = false, bool founder = false, String? ownerUid}) async {
  await db.collection(FsCollections.establishments).doc('le-barav').set({
    'name': 'Le Barav',
    'city': 'Paris 3e',
    'address': '6 rue Charles-François Dupuis, Paris 3e',
    'location': {'lat': 48.8656, 'lng': 2.3644},
    'rating': 4.2,
    'reviewsCount': 86,
    'partner': partner,
    'premium': premium,
    'founder': founder,
    if (ownerUid != null) 'ownerUid': ownerUid,
    if (editorial) ...{
      'tags': ['Tranquille', 'Terrasse'],
      'description': 'Bar à vin chaleureux au cœur du Marais.',
      'openUntil': '22h',
      'contactEmail': 'contact@exemple.fr',
    },
  });
  for (var i = 0; i < wines; i++) {
    await db.collection(FsCollections.establishments).doc('le-barav').collection('wineList').doc('w$i').set({
      'name': 'Vin $i', 'region': 'Bordeaux, France', 'wineId': 'w$i', 'rank': wines - 1 - i, 'glassPrice': 10 + i,
    });
  }
  for (var i = 0; i < reviews; i++) {
    await db.collection(FsCollections.posts).doc('p$i').set({
      'authorId': 'marc',
      'status': 'published',
      'establishmentId': 'le-barav',
      'author': const PostAuthor(id: 'marc', firstname: 'Marc', lastname: 'D.').toJson(),
      'establishment': const {'id': 'le-barav', 'name': 'Le Barav'},
      'rating': 4,
      'description': 'Cave incroyable $i',
      'createdAt': Timestamp.fromDate(DateTime(2026, 1, i + 1)),
    });
  }
  if (editorial) {
    await db.collection(FsCollections.promotions).doc('promo').set({
      'title': '-30% sur les vins nature', 'badge': '-30%', 'establishmentId': 'le-barav', 'validityLabel': 'Valable jusqu\'au 30 juin',
    });
  }
}

Widget _host(FakeFirebaseFirestore db, String id, {List<String>? recorded, String? uid}) => ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => _guestUserProvider()),
        // Uid connecté : `null` = invité (`userProvider` exige GetIt, voir _guestUserProvider).
        myUidProvider.overrideWithValue(uid),
        establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
        wineRepositoryProvider.overrideWithValue(WineRepository(db)),
        wineListReaderProvider.overrideWithValue(WineListReader(db)),
        postRepositoryProvider.overrideWithValue(PostRepository(db)),
        // Pas de Geolocator en test : aucune position → aucune distance affichée.
        lastKnownPositionProvider.overrideWithValue(() async => null),
        statsRecorderProvider.overrideWithValue(StatsRecorder((p) async => recorded?.add('${p['metric']}:${p['targetId']}'))),
      ],
      child: MaterialApp(builder: EasyLoading.init(), home: EstablishmentPage(id: id)),
    );

Future<void> _pump(WidgetTester tester, FakeFirebaseFirestore db, String id, {List<String>? recorded, String? uid, Size size = const Size(400, 2600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_host(db, id, recorded: recorded, uid: uid));
  // pumpAndSettle boucle (animation permanente d'un widget ui_kosmos) : pompes explicites,
  // comme user_profile_page_test. Le délai laisse le FutureProvider résoudre ses lectures.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

void main() {
  testWidgets('fiche complète : identité, tags, description, offre, aperçu vins et avis', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, premium: true);
    await _pump(tester, db, 'le-barav');

    expect(find.text('Le Barav'), findsWidgets);
    expect(find.byType(WsChip), findsNWidgets(2));
    expect(find.textContaining('Bar à vin chaleureux'), findsOneWidget);
    expect(find.byType(WsPromoCard), findsOneWidget);
    expect(find.text('-30% sur les vins nature'), findsOneWidget);
    expect(find.text('-30%'), findsOneWidget);
    expect(tester.widget<WsPromoCard>(find.byType(WsPromoCard)).onTap, isNotNull); // mène à la fiche promotion (p-046)
    // 4 vins en base, 3 en aperçu + le bouton « Voir les N vins ».
    expect(find.byType(WsWineRow), findsNWidgets(kEstablishmentWinePreview));
    expect(find.text('app.establishment.wines-all'), findsOneWidget);
    expect(find.byType(WsReviewCard), findsNWidgets(2));
  });

  group('horaires saisis par le pro (openingHours)', () {
    Future<void> pumpWith(WidgetTester tester, Map<String, dynamic> day) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await db.collection(FsCollections.establishments).doc('le-barav').update({
        'openUntil': '',
        'openingHours': {for (final k in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']) k: day},
      });
      await _pump(tester, db, 'le-barav', size: const Size(400, 3200));
    }

    testWidgets('ouvert : « Ouvert jusqu\'à » et la semaine complète', (tester) async {
      await pumpWith(tester, {'closed': false, 'open': 0, 'close': 1440});
      expect(find.text('app.establishment.open-until'), findsOneWidget);
      expect(find.text('app.establishment.hours.title'), findsOneWidget);
      expect(find.text('app.establishment.days.mon'), findsOneWidget);
      expect(find.text('app.establishment.days.sun'), findsOneWidget);
      expect(find.text('00:00 – 00:00'), findsNWidgets(7));
    });

    testWidgets('fermé toute la semaine : « Fermé actuellement », jours fermés', (tester) async {
      await pumpWith(tester, {'closed': true});
      expect(find.text('app.establishment.hours.closed-now'), findsOneWidget);
      expect(find.text('app.establishment.hours.closed'), findsNWidgets(7));
    });

    testWidgets('sans horaires : aucun bloc', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await _pump(tester, db, 'le-barav');
      expect(find.text('app.establishment.hours.title'), findsNothing);
    });
  });

  testWidgets('non Premium : aucun tag sur la fiche, le reste est affiché', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db, 'le-barav');

    expect(find.byType(WsChip), findsNothing);
    expect(find.text('Tranquille'), findsNothing);
    expect(find.textContaining('Bar à vin chaleureux'), findsOneWidget);
    expect(find.byType(WsWineRow), findsNWidgets(kEstablishmentWinePreview));
  });

  testWidgets('non Premium avec contact : bandeau « Contacter » présent, ✉ absent, même avec un propriétaire', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, ownerUid: 'pro1');
    await _pump(tester, db, 'le-barav');

    expect(find.text('app.establishment.contact'), findsWidgets);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNotNull);
    expect(find.byIcon(WsGlyphs.message), findsNothing);
    expect(find.byKey(const ValueKey(WsIcons.heroShare)), findsOneWidget, reason: 'partager et ⋯ restent');
    expect(find.byKey(const ValueKey(WsIcons.heroMore)), findsOneWidget);
    expect(find.text('Le Barav'), findsWidgets);
  });

  testWidgets('Premium : bandeau « Contacter » et ✉ présents', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, premium: true, ownerUid: 'pro1');
    await _pump(tester, db, 'le-barav');

    expect(find.text('app.establishment.contact'), findsWidgets);
    expect(find.byIcon(WsGlyphs.message), findsWidgets);
  });

  group('modale « Contacter par » : bouton « Message privé »', () {
    Future<void> openContact(WidgetTester tester, FakeFirebaseFirestore db) async {
      await _pump(tester, db, 'le-barav');
      await tester.tap(find.text('app.establishment.contact').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('Premium avec propriétaire : présent, sous Mail / Téléphone', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, premium: true, ownerUid: 'pro1');
      await openContact(tester, db);

      expect(find.text('app.establishment.contact-title'), findsOneWidget);
      expect(find.text('app.establishment.contact-private-message'), findsOneWidget);
    });

    testWidgets('non Premium avec propriétaire : la modale s\'ouvre sans « Message privé »', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, ownerUid: 'pro1');
      await openContact(tester, db);

      expect(find.text('app.establishment.contact-title'), findsOneWidget);
      expect(find.text('app.establishment.contact-private-message'), findsNothing);
    });

    testWidgets('Premium sans propriétaire : absent', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, premium: true);
      await openContact(tester, db);

      expect(find.text('app.establishment.contact-title'), findsOneWidget);
      expect(find.text('app.establishment.contact-private-message'), findsNothing);
    });
  });

  group('marge basse (indicateur d\'accueil, navigation par gestes)', () {
    /// Distance entre le bas du dernier bloc (« Avis », vide) et le bas de la zone défilante, une fois tout en bas.
    Future<double> gapBelowLast(WidgetTester tester) async {
      final scrollable = find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable));
      final position = tester.state<ScrollableState>(scrollable).position;
      for (var i = 0; i < 2; i++) { // le maximum se précise après la mise en page : deux passes
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
      }
      return tester.getBottomLeft(find.byType(CustomScrollView)).dy - tester.getBottomLeft(find.text('app.establishment.reviews-empty')).dy;
    }

    /// Même fiche, d'abord sans inset système puis avec 34 dp en bas (iPhone) : rend l'écart avant et après.
    Future<(double, double)> gapsWithoutAndWithInset(WidgetTester tester, {required bool premium, bool contact = true}) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, reviews: 0, premium: premium, editorial: contact);
      await _pump(tester, db, 'le-barav', size: const Size(400, 700));
      final before = await gapBelowLast(tester);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pump();
      return (before, await gapBelowLast(tester));
    }

    for (final premium in [false, true]) {
      final label = premium ? 'Premium' : 'non Premium';
      testWidgets('$label sans contact (pas de barre basse) : le dernier bloc remonte de l\'inset système', (tester) async {
        final (before, after) = await gapsWithoutAndWithInset(tester, premium: premium, contact: false);
        expect(after, closeTo(before + 34, 0.01));
      });

      testWidgets('$label avec contact (barre « Contacter ») : la mise en page ne change pas', (tester) async {
        final (before, after) = await gapsWithoutAndWithInset(tester, premium: premium);
        expect(after, closeTo(before, 0.01));
      });
    }
  });

  group('badge « Établissement fondateur » (à vie, indépendant de Premium)', () {
    const founderLabel = 'app.establishment.founder';

    testWidgets('fondateur non Premium : le badge est affiché', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, founder: true);
      await _pump(tester, db, 'le-barav');

      expect(find.text(founderLabel), findsOneWidget);
    });

    testWidgets('fondateur Premium : le badge est affiché aussi', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, founder: true, premium: true);
      await _pump(tester, db, 'le-barav');

      expect(find.text(founderLabel), findsOneWidget);
    });

    testWidgets('pas fondateur : aucun badge fondateur, même Premium', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, premium: true);
      await _pump(tester, db, 'le-barav');

      expect(find.text(founderLabel), findsNothing);
    });

    testWidgets('fondateur et partenaire : les deux badges côte à côte', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, founder: true, partner: true);
      await _pump(tester, db, 'le-barav');

      expect(find.text(founderLabel), findsOneWidget);
      expect(find.text('app.establishment.partner'), findsOneWidget);
      // Petit écran : les deux pastilles se réduisent au lieu de déborder de l'image.
      tester.view.physicalSize = const Size(280, 2600);
      await tester.pump();
      expect(tester.getTopRight(find.text(founderLabel)).dx, lessThanOrEqualTo(280));
    });
  });

  testWidgets('établissement inexistant : état indisponible', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, db, 'ghost');

    expect(find.text('app.establishment.unavailable-title'), findsOneWidget);
    expect(find.byType(WsWineRow), findsNothing);
  });

  testWidgets('champs éditoriaux absents (app pro pas encore passée) : blocs masqués, page debout', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 0, reviews: 0, editorial: false, premium: true);
    await _pump(tester, db, 'le-barav');

    expect(find.text('Le Barav'), findsWidgets);
    expect(find.byType(WsChip), findsNothing);
    expect(find.byType(WsPromoCard), findsNothing);
    expect(find.text('app.establishment.wines-empty'), findsOneWidget);
    expect(find.text('app.establishment.reviews-empty'), findsOneWidget);
    // Sans contact renseigné (editorial: false), pas de bandeau « Contacter » Premium ou non.
    expect(find.text('app.establishment.contact'), findsNothing);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNull);
  });

  group('mention « Sélection proposée par l\'établissement » (carte des vins)', () {
    testWidgets('non Premium avec des vins : mention présente', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, wines: 3);
      await _pump(tester, db, 'le-barav');
      expect(find.text('app.establishment.wines-notice'), findsOneWidget);
    });

    testWidgets('Premium : mention absente', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, wines: 3, premium: true);
      await _pump(tester, db, 'le-barav');
      expect(find.text('app.establishment.wines-notice'), findsNothing);
    });

    testWidgets('non Premium sans vin : mention absente', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, wines: 0);
      await _pump(tester, db, 'le-barav');
      expect(find.text('app.establishment.wines-notice'), findsNothing);
    });
  });

  testWidgets('aucun vin en trop : pas de bouton « Voir les N vins »', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: kEstablishmentWinePreview);
    await _pump(tester, db, 'le-barav');

    expect(find.byType(WsWineRow), findsNWidgets(kEstablishmentWinePreview));
    expect(find.text('app.establishment.wines-all'), findsNothing);
  });

  testWidgets('la carte suit l\'ordre du pro', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 4);
    await _pump(tester, db, 'le-barav');

    // rank inversé au seed (w0 → rank 3 … w3 → rank 0) : le premier affiché doit être w3.
    final rows = tester.widgetList<WsWineRow>(find.byType(WsWineRow)).toList();
    expect(rows.first.wine.name, 'Vin 3');
  });

  testWidgets('la carte est plafonnée à 5', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 9);
    await _pump(tester, db, 'le-barav');

    // _wines (establishment_page.dart) tire `total` de `detail.wines.length` : le libellé
    // « Voir les N vins » n'interpole pas en test (pas d'EasyLocalization montée), donc on
    // vérifie directement la donnée qui l'alimente plutôt que le texte rendu.
    final container = ProviderScope.containerOf(tester.element(find.byType(EstablishmentPage)));
    final detail = container.read(establishmentDetailProvider('le-barav')).value;
    expect(detail!.wines.length, 5);
  });

  testWidgets('un partenaire non Premium reste plafonné à 5 (décision du 23/09)', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 9, partner: true);
    await _pump(tester, db, 'le-barav');

    final container = ProviderScope.containerOf(tester.element(find.byType(EstablishmentPage)));
    expect(container.read(establishmentDetailProvider('le-barav')).value!.wines.length, 5);
  });

  testWidgets('un établissement Premium montre toute la carte, dans l\'ordre du pro', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 9, premium: true);
    await _pump(tester, db, 'le-barav');

    final container = ProviderScope.containerOf(tester.element(find.byType(EstablishmentPage)));
    final wines = container.read(establishmentDetailProvider('le-barav')).value!.wines;
    expect(wines.length, 9);
    expect(wines.first.name, 'Vin 8');
    expect(wines.last.name, 'Vin 0');
    // L'aperçu reste de 3 lignes, le bouton « Voir les N vins » mène au reste.
    expect(find.byType(WsWineRow), findsNWidgets(kEstablishmentWinePreview));
    expect(find.text('app.establishment.wines-all'), findsOneWidget);
  });

  testWidgets('la fiche enregistre une vue du profil et une vue de la promo affichée', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    final recorded = <String>[];
    await _pump(tester, db, 'le-barav', recorded: recorded);
    await tester.pump(const Duration(milliseconds: 50));
    expect(recorded, containsAll(['profileView:le-barav', 'promoView:promo']));
  });

  group('Avis', () {
    testWidgets('plus de ligne « Votre note », même avec un ancien avis du compte', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await db.collection(FsCollections.establishments).doc('le-barav').collection('reviews').doc('u1').set({'uid': 'u1', 'note': 4});
      await _pump(tester, db, 'le-barav', uid: 'u1');

      expect(find.text('app.establishment.my-note'), findsNothing);
      expect(find.text('app.establishment.edit-note'), findsNothing);
    });

    testWidgets('la carte affiche la note d\'expérience, à défaut celle de la dégustation ; l\'en-tête lit l\'agrégat', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db, reviews: 2);
      await db.collection(FsCollections.posts).doc('p0').update({'rating': 1, 'establishmentRating': 5});
      await _pump(tester, db, 'le-barav');

      expect(find.text('5/5'), findsOneWidget);
      expect(find.descendant(of: find.byType(WsReviewCard), matching: find.text('4/5')), findsOneWidget, reason: 'carte sans note d\'expérience : note de dégustation');
      expect(find.text('1/5'), findsNothing, reason: 'la note de dégustation est écartée');
      expect(find.text('4,2'), findsWidgets, reason: 'agrégat de la fiche tel quel');
    });
  });
}
