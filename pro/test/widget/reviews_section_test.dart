import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/repository/review_reply_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/widget/reviews_section.dart';

import '../support/spy_router.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: 'pro1', rating: 4.2, reviewsCount: 86);

// `establishment` est requis par `PostModel` (pas de valeur par défaut) : absent du brief d'origine,
// ajouté ici pour compiler.
const _postEst = PostEstablishment(id: 'le-barav', name: 'Le Barav');

PostModel _post(String id, String firstname, String text) => PostModel(
      id: id,
      authorId: 'u-$id',
      establishmentId: 'le-barav',
      author: PostAuthor(id: 'u-$id', firstname: firstname, lastname: 'Martin'),
      establishment: _postEst,
      rating: 4,
      description: text,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    );

/// [premium] vaut `true` par défaut : répondre est un avantage Premium, les tests de réponse sont ceux d'un abonné.
Future<void> _pump(
  WidgetTester tester, {
  List<PostModel> posts = const [],
  Map<String, CommentModel> replies = const {},
  int thisMonth = 12,
  String query = '',
  FakeFirebaseFirestore? db,
  bool premium = true,
  SpyRouter? router,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      myEstablishmentProvider.overrideWith((_) => _est),
      isPremiumProvider.overrideWithValue(premium),
      establishmentReviewsProvider.overrideWith((_) => posts),
      reviewsThisMonthProvider.overrideWith((_) => thisMonth),
      reviewReplyProvider.overrideWith((ref, postId) => replies[postId]),
      reviewReplyRepositoryProvider.overrideWithValue(ReviewReplyRepository(db ?? FakeFirebaseFirestore())),
    ],
    child: withSpyRouter(router ?? SpyRouter(), MaterialApp(builder: EasyLoading.init(), home: Scaffold(body: ReviewsSection(query: query)))),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(_loadFr);

  testWidgets('la carte d\'avis affiche la note d\'expérience, à défaut celle de la dégustation', (tester) async {
    await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave').copyWith(rating: 1, establishmentRating: 5)]);

    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('1/5'), findsNothing);
  });

  testWidgets('synthèse : note, nombre d\'avis, avis du mois, ligne récapitulative', (tester) async {
    await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave')]);

    expect(find.text('4,2'), findsOneWidget);
    expect(find.text('86 avis'), findsOneWidget);
    expect(find.text('+12 ce mois-ci'), findsOneWidget);
    expect(find.text('Note de 4,2 ⭐ sur 86 avis'), findsOneWidget);
  });

  testWidgets('aucun avis ce mois-ci : la mention disparaît', (tester) async {
    await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave')], thisMonth: 0);

    expect(find.textContaining('ce mois-ci'), findsNothing);
  });

  testWidgets('sans réponse : « Répondre » et « Signaler » ; avec réponse : le bloc, plus de « Répondre »', (tester) async {
    await _pump(
      tester,
      posts: [_post('p1', 'Anna', 'Super cave'), _post('p2', 'Bruno', 'Bon accueil')],
      replies: {'p2': const CommentModel(sender: PostAuthor(id: 'pro1', firstname: 'Le Barav'), commentary: 'Merci Bruno !')},
    );

    expect(find.text('Répondre'), findsOneWidget);
    expect(find.text('Signaler'), findsNWidgets(2));
    expect(find.text('Votre réponse'), findsOneWidget);
    expect(find.text('Merci Bruno !'), findsOneWidget);
  });

  testWidgets('la recherche filtre par auteur', (tester) async {
    await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave'), _post('p2', 'Bruno', 'Bon accueil')], query: 'bru');

    expect(find.textContaining('Bruno'), findsOneWidget);
    expect(find.textContaining('Anna'), findsNothing);
  });

  testWidgets('aucun avis : état vide sous la synthèse', (tester) async {
    await _pump(tester);

    expect(find.text('Aucun avis pour le moment.'), findsOneWidget);
    expect(find.text('86 avis'), findsOneWidget);
  });

  testWidgets('répondre : refus du vide, puis publication signée de l\'établissement', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('posts').doc('p1').set({'replyCount': 0});
    await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave')], db: db);

    await tester.tap(find.text('Répondre'));
    await tester.pumpAndSettle();
    expect(find.text('Répondre à Anna'), findsOneWidget);

    await tester.tap(find.text('Publier la réponse'));
    await tester.pump();
    expect(find.text('Écrivez votre réponse.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Merci Anna, à bientôt !');
    await tester.tap(find.text('Publier la réponse'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final docs = (await db.collection('posts').doc('p1').collection('commentary').get()).docs;
    expect(docs.single.data()['commentary'], 'Merci Anna, à bientôt !');
    expect(docs.single.data()['sender']['firstname'], 'Le Barav');
  });

  group('compte non abonné', () {
    testWidgets('« Répondre » ouvre « Abonnement requis » au lieu de la feuille de réponse, et rien n\'est publié', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.collection('posts').doc('p1').set({'replyCount': 0});
      await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave')], db: db, premium: false);

      await tester.tap(find.text('Répondre'));
      await tester.pumpAndSettle();

      expect(find.text('Abonnement requis'), findsOneWidget);
      expect(find.text('Malheureusement, répondre aux avis est réservé aux abonnés. Pour répondre à vos clients, vous devez passer à l’abonnement Premium.', findRichText: true),
          findsOneWidget);
      expect(find.text('Répondre à Anna'), findsNothing, reason: 'la feuille de réponse ne s\'ouvre pas');
      expect((await db.collection('posts').doc('p1').collection('commentary').get()).docs, isEmpty);
    });

    testWidgets('« Voir l\'offre Premium » ouvre la page d\'abonnement', (tester) async {
      final spy = SpyRouter();
      await _pump(tester, posts: [_post('p1', 'Anna', 'Super cave')], premium: false, router: spy);

      await tester.tap(find.text('Répondre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir l’offre Premium'));
      await tester.pumpAndSettle();

      expect(spy.pushed, [isA<PremiumRoute>()]);
    });

    testWidgets('les réponses déjà publiées restent visibles, « Signaler » aussi', (tester) async {
      await _pump(
        tester,
        posts: [_post('p1', 'Anna', 'Super cave'), _post('p2', 'Bruno', 'Bon accueil')],
        replies: {'p2': const CommentModel(sender: PostAuthor(id: 'pro1', firstname: 'Le Barav'), commentary: 'Merci Bruno !')},
        premium: false,
      );

      expect(find.text('Votre réponse'), findsOneWidget);
      expect(find.text('Merci Bruno !'), findsOneWidget);
      expect(find.text('Signaler'), findsNWidgets(2));
    });
  });
}
