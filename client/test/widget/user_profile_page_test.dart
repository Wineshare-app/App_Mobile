import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:skeleton/skeleton.dart' show IsConnectedGuard, IsNotConnectedGuard;
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/view/page/profile/user_profile_page.dart';

const _anna = PostAuthor(id: 'anna', firstname: 'Anna', lastname: 'Clark');

/// Simule un index Firestore manquant (`FAILED_PRECONDITION`) sur la requête posts d'un auteur (I2).
class _FailingPosts extends PostRepository {
  _FailingPosts(super.db);
  @override
  Stream<List<PostModel>> watchByAuthor(String uid, {int limit = 20}) => Stream.error(StateError('index manquant'));
}

/// Fiche du gérant résolue à la demande : laisse le temps de couvrir le profil avant la réponse (revue §4.2).
class _SlowEstablishments extends EstablishmentRepository {
  final Completer<EstablishmentModel?> owner;
  _SlowEstablishments(super.db, this.owner);
  @override
  Future<EstablishmentModel?> byOwner(String uid) => owner.future;
}

/// Anna gère un établissement : sans garde, le profil la redirige (`replace`) vers sa fiche.
class _OwnerEstablishments extends EstablishmentRepository {
  _OwnerEstablishments(super.db);
  @override
  Future<EstablishmentModel?> byOwner(String uid) async => EstablishmentModel(id: 'le-barav', name: 'Le Barav');
}

/// Utilisateur qui a bloqué Anna : `metadata` est privé dans core_kosmos, on surcharge le getter.
class _BlockingUserProvider extends UserProvider {
  _BlockingUserProvider() : super(fromJson: (json, type) => json);
  @override
  UserMetadataModel? get metadata => UserMetadataModel(bloquedUsers: const ['anna']);
}

/// Connecté en tant qu'Anna (cas « moi ») : `user` est privé dans core_kosmos, on surcharge le getter.
class _AnnaUserProvider extends UserProvider {
  _AnnaUserProvider() : super(fromJson: (json, type) => json);
  @override
  UserModel<dynamic>? get user => const UserModel(id: 'anna');
}

/// Routeur espion : retient les routes poussées (le reste de l'API n'est pas utilisé par le test).
class _SpyRouter implements StackRouter {
  final pushed = <PageRouteInfo>[];
  final pushedNamed = <String>[];
  @override
  StackRouter get root => this;
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route);
    return null;
  }

  @override
  Future<T?> pushNamed<T extends Object?>(String path, {Object? includePrefixMatches = false, OnNavigationFailure? onFailure}) async {
    pushedNamed.add(path);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `userProvider` (core_kosmos) résout son thème/config via GetIt (`getAppModel()`), jamais initialisé en test :
/// override par un `UserProvider` invité neutre pour éviter le crash, sans jouer la connexion.
UserProvider _guestUserProvider() => UserProvider(fromJson: (json, type) => json);

Future<void> _seed(FakeFirebaseFirestore db) async {
  await db.collection(FsCollections.users).doc('anna').set({
    'firstname': 'Anna',
    'lastname': 'Clark',
    'userData': {'city': 'Paris', 'postCount': 2, 'wineCount': 1, 'friendCount': 3, 'followerCount': 5, 'badgeXp': {'sommelier': 250}},
  });
  for (var i = 0; i < 2; i++) {
    await db.collection(FsCollections.posts).doc('p$i').set({
      'authorId': 'anna',
      'status': 'published',
      'author': _anna.toJson(),
      'establishment': const {'id': 'e1', 'name': 'Le Barav', 'city': 'Paris'},
      'createdAt': Timestamp.fromDate(DateTime(2026, 1, i + 1)),
    });
  }
}

Widget _host(FakeFirebaseFirestore db, {required String uid, bool asTab = false, PostAuthor? author, PostRepository? posts, EstablishmentRepository? establishments, UserProvider Function()? user}) => ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => (user ?? _guestUserProvider)()),
        userRepositoryProvider.overrideWithValue(UserRepository(db)),
        postRepositoryProvider.overrideWithValue(posts ?? PostRepository(db)),
        followRepositoryProvider.overrideWithValue(FollowRepository(db)),
        establishmentRepositoryProvider.overrideWithValue(establishments ?? EstablishmentRepository(db)),
      ],
      child: MaterialApp(home: UserProfilePage(uid: uid, author: author, asTab: asTab)),
    );

/// Surface de test par défaut (800×600) trop courte pour la page profil (CustomScrollView plein écran) :
/// viewport mobile portrait pour que les slivers pinned aient assez de place.
Future<void> _pump(WidgetTester tester, FakeFirebaseFirestore db, {required String uid, PostAuthor? author, PostRepository? posts, EstablishmentRepository? establishments, UserProvider Function()? user}) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_host(db, uid: uid, author: author, posts: posts, establishments: establishments, user: user));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('tiers non connecté : Suivre et Contacter affichés, 2 tuiles', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db, uid: 'anna', author: _anna);

    expect(find.text('app.user-profile.follow'), findsWidgets);
    expect(find.text('app.user-profile.contact'), findsWidgets);
    expect(find.byType(WsPostTile), findsNWidgets(2));
  });

  testWidgets('onglet Badges : 3 WsBadgeCard', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db, uid: 'anna', author: _anna);

    await tester.tap(find.text('app.user-profile.tabs.badges'));
    await tester.pump();

    expect(find.byType(WsBadgeCard), findsNWidgets(3));
  });

  testWidgets('profil absent sans snapshot : état indisponible', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, db, uid: 'ghost', author: null);

    expect(find.text('app.user-profile.unavailable-title'), findsOneWidget);
    expect(find.byType(WsProfileExpanded), findsNothing);
  });

  testWidgets('barre d\'onglets statique : 5 libellés, aucun onglet actif, profil comme indisponible (spec v2 §4.3)', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db, uid: 'anna', author: _anna);

    expect(tester.widget<WsTabBar>(find.byType(WsTabBar)).index, -1);
    for (final tab in ['home', 'events', 'explore', 'blog', 'profile']) {
      expect(find.text('app.tabs.$tab'), findsOneWidget);
    }
    expect(find.text('app.tabs.messages'), findsNothing);

    await _pump(tester, FakeFirebaseFirestore(), uid: 'ghost', author: null);
    expect(find.text('app.user-profile.unavailable-title'), findsOneWidget);
    expect(find.byType(WsTabBar), findsOneWidget);
  });

  testWidgets('gérant : pas de redirection si le profil n\'est plus la page du dessus (spec v2 §4.2, revue)', (tester) async {
    final owner = Completer<EstablishmentModel?>();
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db, uid: 'anna', author: _anna, establishments: _SlowEstablishments(db, owner));

    tester.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('page du dessus'))));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    owner.complete(EstablishmentModel(id: 'le-barav', name: 'Le Barav'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('page du dessus'), findsOneWidget);
  });

  group('en-tête sur un contenu court (recette 24/09 : bloqué à mi-course, sans retour)', () {
    ScrollPosition position(WidgetTester tester) => tester.state<ScrollableState>(find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))).position;
    double range(WidgetTester tester) {
      final header = tester.widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader).first).delegate;
      return header.maxExtent - header.minExtent;
    }
    double condensedOpacity(WidgetTester tester) =>
        tester.widget<Opacity>(find.ancestor(of: find.text('app.user-profile.condensed'), matching: find.byType(Opacity)).first).opacity;

    testWidgets('2 posts : le défilement atteint toute la plage, condensé visible et son retour touchable', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await _pump(tester, db, uid: 'anna', author: _anna);
      await tester.pumpAndSettle();

      expect(position(tester).maxScrollExtent, moreOrLessEquals(range(tester), epsilon: 0.5));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();

      expect(position(tester).pixels, moreOrLessEquals(range(tester), epsilon: 0.5));
      expect(condensedOpacity(tester), 1);
      expect(find.byType(ButtonBack).hitTestable(), findsOneWidget); // celui du condensé : l'étendu ignore les taps
    });

    testWidgets('geste court arrêté à mi-course : l\'aimant revient à l\'étendu', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await _pump(tester, db, uid: 'anna', author: _anna);
      await tester.pumpAndSettle();

      await tester.timedDrag(find.byType(CustomScrollView), const Offset(0, -60), const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(position(tester).pixels, 0);
    });

    testWidgets('profil bloqué : la plage reste atteignable', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await _pump(tester, db, uid: 'anna', author: _anna, user: _BlockingUserProvider.new);
      await tester.pumpAndSettle();

      expect(find.text('app.user-profile.blocked-title'), findsOneWidget);
      expect(position(tester).maxScrollExtent, moreOrLessEquals(range(tester), epsilon: 0.5));
    });

    testWidgets('onglet Badges : la plage reste atteignable', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      await _pump(tester, db, uid: 'anna', author: _anna);
      await tester.pumpAndSettle();
      await tester.tap(find.text('app.user-profile.tabs.badges'));
      await tester.pumpAndSettle();

      expect(position(tester).maxScrollExtent, greaterThanOrEqualTo(range(tester) - 0.5));
    });
  });

  group('« Modifier mon profil » (recette 24/09 : page vide après Enregistrer)', () {
    testWidgets('pousse Mon compte au-dessus du profil, sur le routeur racine', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      final spy = _SpyRouter();
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(StackRouterScope(controller: spy, stateHash: 0, child: _host(db, uid: 'anna', author: _anna, user: _AnnaUserProvider.new)));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('app.user-profile.edit'));
      await tester.pump();

      expect(spy.pushed.map((r) => r.routeName), [MyAccountRootRoute.name]);
    });

    test('route racine my-account gardée, distincte de app/profile/my-account', () {
      // Chemins racine déclarés sans « / » (comme `app`, `user/:uid`) : un chemin absolu tomberait sur la redirection initiale.
      final router = AppRouter(isConnectedGuard: IsConnectedGuard(), isNotConnectedGuard: IsNotConnectedGuard());
      final root = router.matcher.match('my-account')!.single;
      expect(root.name, MyAccountRootRoute.name);
      expect(root.guards.single, isA<IsConnectedGuard>());
      final nested = router.matcher.match('app/profile/my-account')!.single;
      expect([nested.name, nested.children!.single.name, nested.children!.single.children!.single.name],
          [MaybeLoggedUserAppCoreRoute.name, ProfileParentRoute.name, MyAccountRoute.name]);
    });
  });

  group('messagerie depuis son propre profil, profil en onglet', () {
    Future<_SpyRouter> pumpWithSpy(WidgetTester tester, {UserProvider Function()? user, bool asTab = false, EstablishmentRepository? establishments}) async {
      final db = FakeFirebaseFirestore();
      await _seed(db);
      final spy = _SpyRouter();
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(StackRouterScope(controller: spy, stateHash: 0, child: _host(db, uid: 'anna', author: _anna, user: user, asTab: asTab, establishments: establishments)));
      await tester.pump();
      await tester.pump();
      return spy;
    }

    testWidgets('mon profil : l\'icône de message ouvre la messagerie, plus de roue dentée', (tester) async {
      final spy = await pumpWithSpy(tester, user: _AnnaUserProvider.new);

      expect(find.byTooltip('app.user-profile.settings'), findsNothing);
      await tester.tap(find.byTooltip('app.user-profile.messages').first);
      await tester.pump();

      expect(spy.pushed.map((r) => r.routeName), [MessagesRoute.name]);
    });

    testWidgets('profil d\'un autre : pas d\'icône de message ni de réglages, le menu « ⋯ » reste', (tester) async {
      await pumpWithSpy(tester);

      expect(find.byTooltip('app.user-profile.messages'), findsNothing);
      expect(find.byTooltip('app.user-profile.settings'), findsNothing);
      expect(find.byIcon(WsGlyphs.more), findsWidgets);
      expect(find.byType(ButtonBack), findsWidgets);
      expect(find.byType(WsTabBar), findsOneWidget);
    });

    testWidgets('mon profil : pas de menu « ⋯ »', (tester) async {
      await pumpWithSpy(tester, user: _AnnaUserProvider.new);

      expect(find.byIcon(WsGlyphs.more), findsNothing);
    });

    testWidgets('mon profil en onglet : ni flèche retour ni seconde barre, icône de message présente', (tester) async {
      final spy = await pumpWithSpy(tester, user: _AnnaUserProvider.new, asTab: true);

      expect(find.byType(ButtonBack), findsNothing);
      expect(find.byType(WsTabBar), findsNothing);
      expect(find.text('app.user-profile.edit'), findsWidgets);
      await tester.tap(find.byTooltip('app.user-profile.messages').first);
      await tester.pump();
      expect(spy.pushed.map((r) => r.routeName), [MessagesRoute.name]);
    });

    testWidgets('en onglet, la fiche du gérant ne remplace jamais la coque', (tester) async {
      final db = FakeFirebaseFirestore();
      final spy = await pumpWithSpy(tester, user: _AnnaUserProvider.new, asTab: true, establishments: _OwnerEstablishments(db));
      await tester.pump();

      expect(tester.takeException(), isNull); // `replace` du spy lèverait NoSuchMethodError
      expect(spy.pushed, isEmpty);
    });
  });

  testWidgets('profil absent avec snapshot : nom affiché, ni Suivre ni Contacter (spec v2 §4.1)', (tester) async {
    final db = FakeFirebaseFirestore();
    const ghost = PostAuthor(id: 'ghost2', firstname: 'Bob', lastname: 'X');
    await _pump(tester, db, uid: 'ghost2', author: ghost);

    expect(find.text('Bob X'), findsWidgets);
    expect(find.text('app.user-profile.follow'), findsNothing);
    expect(find.text('app.user-profile.contact'), findsNothing);
  });

  testWidgets('index Firestore manquant : état d\'erreur distinct de « Aucune publication » (I2)', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.users).doc('anna').set({'firstname': 'Anna', 'lastname': 'Clark', 'userData': <String, dynamic>{}});
    await _pump(tester, db, uid: 'anna', author: _anna, posts: _FailingPosts(db));

    expect(find.text('app.user-profile.error-title'), findsOneWidget);
    expect(find.text('app.user-profile.empty-posts-title'), findsNothing);
    expect(find.text('app.feed.retry'), findsOneWidget);

    await tester.tap(find.text('app.feed.retry'));
    await tester.pump();
    await tester.pump();
    expect(find.text('app.user-profile.error-title'), findsOneWidget);
  });

  testWidgets('bio longue : le dépli synchronise la copie de mesure offstage, pas de bandeau vide avant (I1)', (tester) async {
    final db = FakeFirebaseFirestore();
    final longBio = List.filled(10, 'Une phrase assez longue pour dépasser quatre lignes de bio.').join(' ');
    await db.collection(FsCollections.users).doc('anna').set({
      'firstname': 'Anna', 'lastname': 'Clark',
      'userData': {'bio': longBio, 'city': 'Paris', 'postCount': 2, 'wineCount': 1, 'friendCount': 3, 'followerCount': 5},
    });
    await _pump(tester, db, uid: 'anna', author: _anna);
    await tester.pump();

    // Repliée : la copie visible ET la copie de mesure offstage utilisent WsExpandableText (bioMaxLines
    // identique), donc la hauteur mesurée est celle du texte tronqué — pas de bandeau vide. `skipOffstage:
    // false` pour compter la copie de mesure (les finders l'excluent par défaut).
    expect(find.byType(WsExpandableText, skipOffstage: false), findsNWidgets(2));
    expect(find.text(longBio), findsNothing);

    // find.byType (par défaut skipOffstage: true) ne trouve QUE la copie visible, réellement hit-testable.
    await tester.tap(find.byType(WsExpandableText));
    await tester.pump();
    await tester.pump();

    // Dépliée : les deux copies basculent ensemble sur un Text brut non tronqué (même bioMaxLines: null).
    expect(find.byType(WsExpandableText, skipOffstage: false), findsNothing);
    expect(find.text(longBio, skipOffstage: false), findsNWidgets(2));
  });
}
