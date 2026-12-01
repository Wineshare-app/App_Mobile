import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton/skeleton.dart' show IsConnectedGuard, IsNotConnectedGuard;
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/main.dart' show initModel;
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/messages_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/view/shell/app_shell_page.dart';

class _Pass implements IsConnectedGuard, IsNotConnectedGuard {
  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) => resolver.next(true);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Vrai routeur de l'app (mêmes routes, mêmes chemins, mêmes niveaux imbriqués) ; seules les coquilles qui
/// exigent Firebase sont remplacées : `MaybeLoggedUserAppCorePage` par un `AutoRouter` nu, `AppShellPage` par ses onglets (Accueil et Profil, avec la vraie barre).
class _TestAppRouter extends AppRouter {
  _TestAppRouter(_Pass g) : super(isConnectedGuard: g, isNotConnectedGuard: g);

  @override
  Map<String, PageFactory> get pagesMap => {
        ...super.pagesMap,
        MaybeLoggedUserAppCoreRoute.name: (data) => MaterialPageX<dynamic>(routeData: data, child: const Material(child: AutoRouter())),
        AppShellRoute.name: (data) => MaterialPageX<dynamic>(
            routeData: data,
            child: AutoTabsRouter(
              routes: const [HomeRoute(), ProfileTabRoute()],
              builder: (ctx, child, _) {
                final tabs = AutoTabsRouter.of(ctx);
                return Scaffold(
                  body: child,
                  bottomNavigationBar: WsTabBar(index: tabs.activeIndex, onTap: tabs.setActiveIndex, items: [AppShellPage.items.first, AppShellPage.items.last]),
                );
              },
            )),
        EventsRoute.name: (data) => MaterialPageX<dynamic>(routeData: data, child: const SizedBox()),
      };
}

class _AnnaUserProvider extends UserProvider {
  _AnnaUserProvider() : super(fromJson: (json, type) => json);
  @override
  UserModel<dynamic>? get user => const UserModel(id: 'anna');
}

void main() {
  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );
    if (!GetIt.instance.isRegistered<AppModel<Object?>>()) GetIt.instance.registerSingleton<AppModel<Object?>>(initModel());
  });

  Future<_TestAppRouter> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    addTearDown(tester.view.reset);
    final previous = currentAuthUid;
    currentAuthUid = () => 'anna';
    addTearDown(() => currentAuthUid = previous);
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.users).doc('anna').set({'firstname': 'Anna', 'lastname': 'Clark'});
    final router = _TestAppRouter(_Pass());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => _AnnaUserProvider()),
        userRepositoryProvider.overrideWithValue(UserRepository(db)),
        postRepositoryProvider.overrideWithValue(PostRepository(db)),
        followRepositoryProvider.overrideWithValue(FollowRepository(db)),
        establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
        myUidProvider.overrideWithValue('anna'),
        blockedIdsProvider.overrideWithValue(const {}),
        conversationsProvider.overrideWithValue(const []),
        friendshipsProvider.overrideWith((ref) => Stream.value(const [])),
        feedControllerProvider.overrideWith((ref) => FeedController(PostRepository(db))),
      ],
      child: MaterialApp.router(
        routerDelegate: router.delegate(),
        routeInformationParser: router.defaultRouteParser(),
        builder: (_, child) {
          final r = GetIt.instance<AppModel<Object?>>().responsive;
          return ResponsiveWrapper.builder(BouncingScrollWrapper(child: child!), minWidth: r.minWidth, maxWidth: r.maxWidth, breakpoints: r.breakpoints);
        },
      ),
    ));
    await tester.pumpAndSettle();
    return router;
  }

  String stack(_TestAppRouter r) => '${r.currentPath} | ${r.stack.map((e) => e.name).toList()}';

  Future<void> back(WidgetTester tester, String how) async {
    switch (how) {
      case 'balayage iOS':
        await tester.dragFrom(const Offset(2, 400), const Offset(600, 0));
      case 'retour Android':
        await tester.binding.handlePopRoute();
      default:
        await tester.tap(find.byType(ButtonBack).first);
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(WsTabBar), matching: find.text(label)));
    await tester.pumpAndSettle();
  }

  /// Un aller-retour : onglet Profil → icône de message → Messages → retour au profil → onglet Accueil.
  Future<void> messagesLoop(WidgetTester tester, _TestAppRouter router, int n, {required String how}) async {
    debugPrint('[$n] DEPART ${stack(router)}');
    await tapTab(tester, 'Profil');
    expect(find.byType(ButtonBack), findsNothing, reason: 'onglet Profil : pas de flèche retour');
    expect(find.byTooltip('Paramètres'), findsNothing, reason: 'plus de roue dentée');

    await tester.tap(find.byTooltip('Messages').first);
    await tester.pumpAndSettle();
    debugPrint('[$n] MESSAGES ${stack(router)}');
    expect(find.text('Conversations'), findsOneWidget, reason: 'la messagerie poussée (pas une page vide)');
    expect(router.stack.map((e) => e.name), ['MaybeLoggedUserAppCoreRoute', 'MessagesRoute'], reason: 'messagerie poussée en racine');

    await back(tester, how);
    debugPrint('[$n] RETOUR ${stack(router)}');
    expect(find.byTooltip('Messages'), findsWidgets, reason: 'retour de la messagerie au profil');
    expect(find.text('Conversations'), findsNothing);
    expect(router.stack.map((e) => e.name), ['MaybeLoggedUserAppCoreRoute'], reason: 'pile racine saine');

    await tapTab(tester, 'Accueil');
    expect(find.byType(WsAvatar), findsWidgets);
  }

  /// Un aller-retour : accueil → avatar → Paramètres → retour → accueil.
  Future<void> settingsLoop(WidgetTester tester, _TestAppRouter router, int n, {required String how}) async {
    debugPrint('[$n] DEPART ${stack(router)}');
    await tester.tap(find.byType(WsAvatar).first);
    await tester.pumpAndSettle();
    debugPrint('[$n] PARAMETRES ${stack(router)}');
    expect(find.text('Sécurité du compte'), findsOneWidget, reason: 'les Paramètres (pas une page vide)');

    await back(tester, how);
    debugPrint('[$n] RETOUR ${stack(router)}');
    expect(find.text('Sécurité du compte'), findsNothing);
    expect(find.byType(WsAvatar), findsWidgets, reason: 'retour des Paramètres à l\'accueil');
    expect(router.stack.map((e) => e.name), ['MaybeLoggedUserAppCoreRoute'], reason: 'pile racine saine');
  }

  for (final how in ['flèche retour', 'retour Android', 'balayage iOS']) {
    testWidgets('onglet Profil → messagerie → retour, puis accueil → avatar → Paramètres → retour, trois tours ($how)', (tester) async {
      if (how == 'balayage iOS') debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final router = await pumpApp(tester);
        for (var n = 1; n <= 3; n++) {
          await messagesLoop(tester, router, n, how: how);
        }
        for (var n = 1; n <= 3; n++) {
          await settingsLoop(tester, router, n, how: how);
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
