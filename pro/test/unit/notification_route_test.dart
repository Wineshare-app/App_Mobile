import 'dart:async';
import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/util/notification_route.dart';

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

const _mine = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: 'pro1');

String _meta(String route) => jsonEncode({'route': route, 'notificationId': 'post-p1'});

void main() {
  group('resolveNotificationRoute : seule la fiche du pro est suivie, vers son aperçu', () {
    test('sa propre fiche : l\'aperçu (p-096)', () {
      final r = resolveNotificationRoute('/establishment/le-barav', ownEstablishmentId: 'le-barav');

      expect(r?.routeName, EstablishmentPreviewRoute.name);
    });

    test('la fiche d\'un autre établissement est ignorée', () {
      expect(resolveNotificationRoute('/establishment/un-autre', ownEstablishmentId: 'le-barav'), isNull);
    });

    test('fiche pas encore chargée (ou pas de fiche) : ignoré, même si l\'identifiant est bien formé', () {
      expect(resolveNotificationRoute('/establishment/le-barav', ownEstablishmentId: null), isNull);
    });

    test('les autres types de route sont ignorés', () {
      for (final other in ['/post/le-barav', '/user/le-barav', '/event/le-barav', '/notifications', '/chat/le-barav']) {
        expect(resolveNotificationRoute(other, ownEstablishmentId: 'le-barav'), isNull, reason: other);
      }
    });

    test('route mal formée : ignorée', () {
      for (final bad in <String?>[
        null,
        '',
        'establishment/le-barav', // pas de slash initial
        '/establishment/',
        '/establishment',
        '/establishment/le-barav/x',
        '/establishment/le-barav/',
        '/Establishment/le-barav',
        '/establishment/le barav',
        '/establishment/le-barav?x=1',
        '/establishment/le-barav#x',
        '/establishment/../user',
        '/establishment/é',
        '/establishment/le-barav\n', // `\$` ne doit pas tolérer le saut de ligne final
        '\n/establishment/le-barav',
        ' /establishment/le-barav',
        'https://evil.example/establishment/le-barav',
        '//evil.example/establishment/le-barav',
      ]) {
        expect(resolveNotificationRoute(bad, ownEstablishmentId: 'le-barav'), isNull, reason: '$bad');
      }
    });
  });

  group('pushRoutePath : charge d\'un push (`metadata` = JSON texte)', () {
    test('metadata en JSON texte, comme le serveur l\'envoie', () {
      expect(pushRoutePath({'type': 'post', 'metadata': _meta('/establishment/le-barav')}), '/establishment/le-barav');
    });

    test('metadata déjà décodé (Map) accepté', () {
      expect(pushRoutePath({'metadata': {'route': '/establishment/le-barav'}}), '/establishment/le-barav');
    });

    test('route absente, mal typée, metadata illisible ou absent : null', () {
      expect(pushRoutePath({'metadata': jsonEncode({'uid': 'u1'})}), isNull);
      expect(pushRoutePath({'metadata': jsonEncode({'route': 3})}), isNull);
      expect(pushRoutePath({'metadata': jsonEncode(['/establishment/le-barav'])}), isNull);
      expect(pushRoutePath({'metadata': '{pas du json'}), isNull);
      expect(pushRoutePath({'metadata': 7}), isNull);
      expect(pushRoutePath({'type': 'post'}), isNull);
      expect(pushRoutePath(const {}), isNull);
    });
  });

  group('openNotificationRoute : attend la fiche, puis ouvre l\'aperçu sur le routeur racine', () {
    late _SpyRouter spy;
    late BuildContext context;

    setUp(() => spy = _SpyRouter());

    Future<void> mount(WidgetTester tester, Future<EstablishmentModel?> Function() fiche) => tester.pumpWidget(ProviderScope(
          overrides: [myEstablishmentProvider.overrideWith((_) => fiche())],
          child: StackRouterScope(
            controller: spy,
            stateHash: 0,
            child: Builder(builder: (c) {
              context = c;
              return const SizedBox();
            }),
          ),
        ));

    testWidgets('fiche déjà chargée : l\'aperçu est ouvert', (tester) async {
      await mount(tester, () async => _mine);

      await openNotificationRoute(context, '/establishment/le-barav');

      expect(spy.pushed.single.routeName, EstablishmentPreviewRoute.name);
    });

    testWidgets('fiche pas encore chargée (démarrage à froid) : rien avant qu\'elle arrive, puis l\'aperçu', (tester) async {
      final loading = Completer<EstablishmentModel?>();
      await mount(tester, () => loading.future);

      final opening = openNotificationRoute(context, '/establishment/le-barav');
      await tester.pump();
      expect(spy.pushed, isEmpty);

      loading.complete(_mine);
      await opening;

      expect(spy.pushed.single.routeName, EstablishmentPreviewRoute.name);
    });

    testWidgets('fiche d\'un autre, compte sans fiche, autre type de route, route nulle : rien', (tester) async {
      await mount(tester, () async => _mine);
      await openNotificationRoute(context, '/establishment/un-autre');
      await openNotificationRoute(context, '/post/p1');
      await openNotificationRoute(context, null);

      await mount(tester, () async => null);
      await openNotificationRoute(context, '/establishment/le-barav');

      expect(spy.pushed, isEmpty);
    });

    testWidgets('fiche illisible (erreur réseau) : ignoré, sans exception', (tester) async {
      await mount(tester, () async => throw StateError('hors ligne'));

      await openNotificationRoute(context, '/establishment/le-barav');

      expect(spy.pushed, isEmpty);
    });

    testWidgets('contexte démonté (app fermée entre-temps) : sans effet, sans exception', (tester) async {
      await mount(tester, () async => _mine);
      await tester.pumpWidget(const SizedBox());

      await openNotificationRoute(context, '/establishment/le-barav');

      expect(spy.pushed, isEmpty);
    });

    testWidgets('contexte démonté pendant l\'attente de la fiche : rien n\'est poussé', (tester) async {
      final loading = Completer<EstablishmentModel?>();
      await mount(tester, () => loading.future);

      final opening = openNotificationRoute(context, '/establishment/le-barav');
      await tester.pumpWidget(const SizedBox());
      loading.complete(_mine);
      await opening;

      expect(spy.pushed, isEmpty);
    });

    testWidgets('openPushRoute lit la route de la charge du push', (tester) async {
      await mount(tester, () async => _mine);

      await openPushRoute(context, {'type': 'post', 'metadata': _meta('/establishment/le-barav')});
      await openPushRoute(context, {'type': 'reply', 'metadata': _meta('/post/p1')});
      await openPushRoute(context, const {});

      expect(spy.pushed.map((r) => r.routeName), [EstablishmentPreviewRoute.name]);
    });

    testWidgets('openPushPayload : charge de la notification locale (data du push en JSON texte)', (tester) async {
      await mount(tester, () async => _mine);

      await openPushPayload(context, jsonEncode({'type': 'post', 'metadata': _meta('/establishment/le-barav')}));
      await openPushPayload(context, null);
      await openPushPayload(context, '');
      await openPushPayload(context, 'pas du json');
      await openPushPayload(context, '["/establishment/le-barav"]');
      await openPushPayload(context, jsonEncode({'metadata': _meta('/chat/x')}));

      expect(spy.pushed.map((r) => r.routeName), [EstablishmentPreviewRoute.name]);
    });
  });
}
