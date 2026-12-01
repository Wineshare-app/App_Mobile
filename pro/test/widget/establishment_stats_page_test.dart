import 'dart:async';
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
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/provider/stats_provider.dart';
import 'package:wineshare_pro/repository/stats_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_stats_page.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';
import 'package:wineshare_pro/view/widget/stats_cards.dart';

import '../support/spy_router.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');

class _FailingStats extends StatsRepository {
  _FailingStats() : super(FakeFirebaseFirestore());
  @override
  Stream<Map<String, Map<String, int>>> watchRange(String estId, {required String from, required String to}) =>
      Stream.error(StateError('hors ligne'));
}

/// Flux qui n'émet jamais : l'écran reste en chargement.
class _PendingStats extends StatsRepository {
  _PendingStats() : super(FakeFirebaseFirestore());
  @override
  Stream<Map<String, Map<String, int>>> watchRange(String estId, {required String from, required String to}) =>
      StreamController<Map<String, Map<String, int>>>().stream;
}

/// [premium] vaut `true` par défaut : les tuiles et la carte « Activité » sont celles d'un abonné ; le non-abonné a son groupe.
Future<Widget> _host({
  EstablishmentModel? establishment = _est,
  Map<String, Map<String, Object>> docs = const {},
  StatsRepository? repository,
  bool premium = true,
  SpyRouter? router,
  List<PostModel> reviews = const [],
  List<PostModel> Function()? readReviews,
}) async {
  final db = FakeFirebaseFirestore();
  final stats = db.collection(FsCollections.establishments).doc('le-barav').collection('stats');
  for (final e in docs.entries) {
    await stats.doc(e.key).set(e.value);
  }
  return ProviderScope(
    overrides: [
      myEstablishmentProvider.overrideWith((_) => establishment),
      isPremiumProvider.overrideWithValue(premium),
      statsRepositoryProvider.overrideWithValue(repository ?? StatsRepository(db)),
      establishmentReviewsProvider.overrideWith((_) => readReviews == null ? reviews : readReviews()),
      statsTodayProvider.overrideWithValue(() => DateTime(2026, 9, 23, 10)),
    ],
    child: withSpyRouter(router ?? SpyRouter(), const MaterialApp(home: Scaffold(body: EstablishmentStatsPage()))),
  );
}

Future<void> _pump(WidgetTester tester, Widget host) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(host);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

PostModel _review(String id, DateTime at) => PostModel(
      id: id,
      authorId: 'u-$id',
      establishmentId: 'le-barav',
      author: const PostAuthor(id: 'u', firstname: 'Léa', lastname: 'Martin'),
      establishment: const PostEstablishment(id: 'le-barav', name: 'Le Barav'),
      rating: 4,
      createdAt: at,
    );

/// Même jeu que `stats_period_test` : 1248 vues (+20 %), 96 clics, 5 j'aime ; Toutes les interactions 1349 (+18 %).
const _week = {
  'd-2026-09-23': {'clicks': 96, 'likes': 5, 'profileViews': 1248},
  'd-2026-09-16': {'profileViews': 1040},
  'd-2026-09-12': {'clicks': 100},
  'm-2026-09': {'clicks': 7},
  'm-2025-09': {'clicks': 14},
};

void main() {
  setUpAll(_loadFr);

  testWidgets('7 jours : en-tête, 6 tuiles, nombres à la française, pastilles', (tester) async {
    await _pump(tester, await _host(docs: _week));
    expect(find.text('Statistiques'), findsOneWidget);
    expect(find.textContaining('Le Barav'), findsOneWidget);
    for (final label in ['Vues du profil', 'Vues événements', 'Vues promotions', 'Toutes les interactions', 'Itinéraire', 'Avis']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('1 248'), findsOneWidget);
    expect(find.text('1 349'), findsOneWidget); // Toutes les interactions = 96 + 5 + 1248
    expect(find.text('+20%'), findsOneWidget);
    expect(find.text('+18%'), findsNWidgets(2)); // tuile et Activité : 1349 contre 1140 → 18,3 %
    // Autres tuiles : période précédente à 0 → pas de pastille.
    expect(find.textContaining('%'), findsNWidgets(3));
    // Histogramme : 7 étiquettes, aujourd'hui (mercredi) en dernier, le jeudi 17 en premier.
    expect(find.text('MER'), findsOneWidget);
    expect(find.text('JEU'), findsOneWidget);
  });

  testWidgets('12 mois : 12 étiquettes de mois et variation annuelle', (tester) async {
    await _pump(tester, await _host(docs: _week));
    await tester.tap(find.text('12 mois'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    for (final m in ['OCT', 'JAN', 'SEP']) {
      expect(find.text(m), findsOneWidget, reason: m);
    }
    // Interactions et Activité : 7 contre 14 → -50 %.
    expect(find.text('-50%'), findsNWidgets(2));
  });

  testWidgets('fiche sans données : zéros et aucune pastille', (tester) async {
    await _pump(tester, await _host());
    expect(find.text('0'), findsNWidgets(6));
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('compte sans fiche : invitation à la créer', (tester) async {
    await _pump(tester, await _host(establishment: null));
    expect(find.text('Créez la fiche de votre établissement pour suivre ses statistiques.'), findsOneWidget);
  });

  testWidgets('chargement : indicateur tant que les compteurs ne sont pas arrivés', (tester) async {
    await _pump(tester, await _host(repository: _PendingStats()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('erreur de lecture : message et « Réessayer »', (tester) async {
    await _pump(tester, await _host(repository: _FailingStats()));
    expect(find.text('Statistiques indisponibles'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  group('compte non abonné', () {
    testWidgets('5 tuiles seulement, avec leur variation ; ni Toutes les interactions, ni carte « Activité »', (tester) async {
      await _pump(tester, await _host(docs: _week, premium: false));
      for (final label in ['Vues du profil', 'Vues événements', 'Vues promotions', 'Itinéraire', 'Avis']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.byType(StatsTileCard), findsNWidgets(5));
      expect(find.text('Toutes les interactions'), findsNothing);
      expect(find.byType(StatsActivityCard), findsNothing);
      expect(find.text('Activité'), findsNothing);
      // Les nombres des tuiles visibles sont intacts ; ceux des tuiles masquées (1 349 interactions) ne fuient pas.
      expect(find.text('1 248'), findsOneWidget);
      expect(find.text('+20%'), findsOneWidget);
      expect(find.text('1 349'), findsNothing);
      expect(find.text('+18%'), findsNothing); // la variation de l'Activité
      expect(find.textContaining('%'), findsOneWidget);
      // L'histogramme est parti avec la carte : plus d'étiquettes de jours.
      expect(find.text('MER'), findsNothing);
    });

    testWidgets('un seul bloc verrouillé « Statistiques complètes » ouvre la page d\'abonnement', (tester) async {
      final spy = SpyRouter();
      await _pump(tester, await _host(docs: _week, premium: false, router: spy));
      expect(find.byType(QuotaBanner), findsOneWidget);
      expect(find.textContaining('Statistiques complètes', findRichText: true), findsOneWidget);
      expect(find.textContaining('Passez à l’offre Premium', findRichText: true), findsOneWidget);

      await tester.tap(find.byType(QuotaBanner));
      expect(spy.pushed, [isA<PremiumRoute>()]);
    });

    testWidgets('la période reste sélectionnable', (tester) async {
      await _pump(tester, await _host(docs: _week, premium: false));
      await tester.tap(find.text('12 mois'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(StatsTileCard), findsNWidgets(5));
      expect(find.byType(QuotaBanner), findsOneWidget);
    });
  });

  group('avis', () {
    final reviews = [_review('a', DateTime(2026, 9, 22)), _review('b', DateTime(2026, 9, 1))];

    testWidgets('tuile Avis : 1 sur 7 jours, 2 sur 30 jours, visible en compte gratuit', (tester) async {
      await _pump(tester, await _host(premium: false, reviews: reviews));
      expect(find.text('Avis'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.text('30 jours'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('avis illisibles : Statistiques indisponibles', (tester) async {
      await _pump(tester, await _host(readReviews: () => throw StateError('hors ligne')));
      expect(find.text('Statistiques indisponibles'), findsOneWidget);
    });

    testWidgets('Réessayer relance la lecture des avis et affiche les tuiles', (tester) async {
      var calls = 0;
      await _pump(tester, await _host(readReviews: () {
        calls++;
        if (calls == 1) throw StateError('hors ligne');
        return reviews;
      }));
      expect(calls, 1);
      expect(find.text('Statistiques indisponibles'), findsOneWidget);

      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, 2);
      expect(find.byType(StatsTileCard), findsNWidgets(6));
    });
  });

  testWidgets('compte abonné : 6 tuiles, carte « Activité » et aucun bloc verrouillé', (tester) async {
    await _pump(tester, await _host(docs: _week));
    expect(find.byType(StatsTileCard), findsNWidgets(6));
    expect(find.byType(StatsActivityCard), findsOneWidget);
    expect(find.byType(QuotaBanner), findsNothing);
  });
}
