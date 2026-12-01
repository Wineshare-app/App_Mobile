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
import 'package:wineshare_pro/provider/notification_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_tab_page.dart';
import 'package:wineshare_pro/view/widget/notification_bell.dart';

/// Routeur espion : retient les routes poussées (le reste de l'API n'est pas utilisé).
class _SpyRouter implements StackRouter {
  final pushed = <PageRouteInfo>[];
  @override
  StackRouter get root => this;
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `MediaStorage` sans Firebase : le formulaire de l'onglet construit le contrôleur, il n'envoie rien ici.
class _NoStorage extends MediaStorage {}

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: 'pro1');

/// L'onglet Établissement entier (en-tête compris), comme le shell le monte.
Future<_SpyRouter> _pumpTab(WidgetTester tester, {required int unread, double width = 400}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final spy = _SpyRouter();
  await tester.pumpWidget(StackRouterScope(
    controller: spy,
    stateHash: 0,
    child: ProviderScope(
      overrides: [
        unreadCountProvider.overrideWithValue(unread),
        myEstablishmentProvider.overrideWith((_) async => _est),
        profileImageBackfillProvider.overrideWithValue((_) async {}),
        establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(FakeFirebaseFirestore())),
        mediaStorageProvider.overrideWithValue(_NoStorage()),
      ],
      child: const MaterialApp(home: Scaffold(body: EstablishmentTabPage())),
    ),
  ));
  await tester.pumpAndSettle();
  return spy;
}

void main() {
  setUpAll(() {
    Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );
    // Un tap qui rate sa cible rendrait « rien n'est poussé » vrai pour de mauvaises raisons.
    WidgetController.hitTestWarningShouldBeFatal = true;
  });

  group('cloche isolée', () {
    Future<void> pump(WidgetTester tester, int unread) => tester.pumpWidget(ProviderScope(
          overrides: [unreadCountProvider.overrideWithValue(unread)],
          child: const MaterialApp(home: Scaffold(body: Center(child: NotificationBell()))),
        ));

    testWidgets('aucune non lue : la cloche seule, sans pastille', (tester) async {
      await pump(tester, 0);

      expect(find.byIcon(WsGlyphs.notification), findsOneWidget);
      expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);
    });

    testWidgets('pastille avec le nombre de non lues du fournisseur', (tester) async {
      await pump(tester, 3);

      expect(find.descendant(of: find.byKey(WsNotificationBell.badgeKey), matching: find.text('3')), findsOneWidget);
    });

    testWidgets('au-delà de 9 : « 9+ » (clé de traduction)', (tester) async {
      await pump(tester, 10);

      expect(find.text('9+'), findsOneWidget);
    });

    testWidgets('la pastille suit le flux : elle apparaît puis disparaît avec les non lues', (tester) async {
      final count = StateProvider<int>((_) => 0);
      await tester.pumpWidget(ProviderScope(
        overrides: [unreadCountProvider.overrideWith((ref) => ref.watch(count))],
        child: const MaterialApp(home: Scaffold(body: Center(child: NotificationBell()))),
      ));
      expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);

      final container = ProviderScope.containerOf(tester.element(find.byType(NotificationBell)));
      container.read(count.notifier).state = 2;
      await tester.pump();
      expect(find.text('2'), findsOneWidget);

      container.read(count.notifier).state = 0;
      await tester.pump();
      expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);
    });
  });

  group('en-tête de l\'onglet Établissement', () {
    testWidgets('non lues : la pastille du nombre est dans l\'en-tête', (tester) async {
      await _pumpTab(tester, unread: 3);

      expect(find.descendant(of: find.byKey(WsNotificationBell.badgeKey), matching: find.text('3')), findsOneWidget);
    });

    testWidgets('aucune non lue : la cloche sans pastille', (tester) async {
      await _pumpTab(tester, unread: 0);

      expect(find.byIcon(WsGlyphs.notification), findsOneWidget);
      expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);
    });

    testWidgets('tap sur la cloche : la page du fil, poussée sur le routeur racine', (tester) async {
      final spy = await _pumpTab(tester, unread: 2);

      await tester.tap(find.byIcon(WsGlyphs.notification));

      expect(spy.pushed.single.routeName, NotificationsRoute.name);
    });

    testWidgets('statistiques, aperçu et cloche sur une seule ligne, alignés et sans débordement, même sur un petit écran', (tester) async {
      for (final width in [320.0, 400.0]) {
        await _pumpTab(tester, unread: 12, width: width);

        final stats = tester.getCenter(find.byIcon(WsGlyphs.chart));
        final eye = tester.getCenter(find.byIcon(WsGlyphs.eye));
        final bell = tester.getCenter(find.byIcon(WsGlyphs.notification));
        expect(bell.dy, closeTo(eye.dy, 0.5), reason: 'largeur $width');
        expect(stats.dy, closeTo(eye.dy, 0.5), reason: 'largeur $width');
        expect(stats.dx, lessThan(eye.dx));
        expect(eye.dx, lessThan(bell.dx));
        expect(bell.dx - eye.dx, closeTo(eye.dx - stats.dx, 0.5), reason: 'même emplacement que les icônes voisines, à $width');
        expect(tester.getTopRight(find.byKey(WsNotificationBell.badgeKey)).dx, lessThanOrEqualTo(width), reason: 'pastille hors écran à $width');
        expect(tester.takeException(), isNull, reason: 'largeur $width');
      }
    });
  });
}
