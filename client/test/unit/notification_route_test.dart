import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/notification_route.dart';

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

void main() {
  group('resolveNotificationRoute : liste blanche ^/(post|user|event|establishment)/[A-Za-z0-9_-]+\$', () {
    void expectRoute(PageRouteInfo? r, String name, Map<String, String> params) {
      expect(r?.routeName, name);
      expect(r?.rawPathParams, params);
    }

    test('les quatre destinations autorisées, avec leur identifiant', () {
      expectRoute(resolveNotificationRoute('/post/p1'), PostRoute.name, {'id': 'p1'});
      expectRoute(resolveNotificationRoute('/user/u_1-2'), UserProfileRoute.name, {'uid': 'u_1-2'});
      expectRoute(resolveNotificationRoute('/event/e1'), EventRoute.name, {'id': 'e1'});
      expectRoute(resolveNotificationRoute('/establishment/s1'), EstablishmentRoute.name, {'id': 's1'});
    });

    test('un commentaire ou une réponse ouvre la publication sur sa feuille de commentaires', () {
      bool opens(String? type) => (resolveNotificationRoute('/post/p1', type: type)! as PostRoute).args!.openComments;

      expect(opens('comment'), isTrue);
      expect(opens('reply'), isTrue);
      expect(opens('like'), isFalse);
      expect(opens(null), isFalse);
    });

    test('tout le reste est ignoré', () {
      for (final bad in <String?>[
        null,
        '',
        'post/p1', // pas de slash initial
        '/post/',
        '/post',
        '/post/a/b',
        '/post/a/',
        '/chat/x',
        '/notifications',
        '/auth/login',
        '/POST/p1',
        '/post/a b',
        '/post/a?x=1',
        '/post/a#x',
        '/post/../user',
        '/post/é',
        '/post/p1\n', // `\$` ne doit pas tolérer le saut de ligne final
        '\n/post/p1',
        ' /post/p1',
        'https://evil.example/post/p1',
        '//evil.example/post/p1',
        'javascript:alert(1)',
      ]) {
        expect(resolveNotificationRoute(bad), isNull, reason: '$bad');
      }
    });
  });

  group('resolvePushRoute : data d\'un push (`metadata` = JSON texte)', () {
    String meta(Object? v) => jsonEncode(v);

    test('metadata en JSON texte, comme le serveur l\'envoie', () {
      final r = resolvePushRoute({'type': 'like', 'metadata': meta({'route': '/post/p1', 'notificationId': 'like-p1-bob'})});
      expect(r?.routeName, PostRoute.name);
      expect(r?.rawPathParams, {'id': 'p1'});
    });

    test('le type du push (comment, reply) ouvre les commentaires', () {
      final r = resolvePushRoute({'type': 'reply', 'metadata': meta({'route': '/post/p1'})})! as PostRoute;
      expect(r.args!.openComments, isTrue);
    });

    test('metadata déjà décodé (Map) accepté', () {
      expect(resolvePushRoute({'metadata': {'route': '/event/e1'}})!.routeName, EventRoute.name);
    });

    test('route hors liste blanche, absente, mal typée, metadata illisible ou absent : ignoré', () {
      expect(resolvePushRoute({'metadata': meta({'route': '/chat/x'})}), isNull);
      expect(resolvePushRoute({'metadata': meta({'route': 'https://evil.example'})}), isNull);
      expect(resolvePushRoute({'metadata': meta({'uid': 'u1'})}), isNull); // push d'ami existant : pas de route
      expect(resolvePushRoute({'metadata': meta({'route': 3})}), isNull);
      expect(resolvePushRoute({'metadata': meta(['/post/p1'])}), isNull);
      expect(resolvePushRoute({'metadata': '{pas du json'}), isNull);
      expect(resolvePushRoute({'metadata': 7}), isNull);
      expect(resolvePushRoute({'type': 'like'}), isNull);
      expect(resolvePushRoute(const {}), isNull);
    });
  });

  group('openPushRoute', () {
    String meta(String route) => jsonEncode({'route': route});

    testWidgets('pousse la route résolue sur le routeur racine', (tester) async {
      final spy = _SpyRouter();
      late BuildContext context;
      await tester.pumpWidget(StackRouterScope(controller: spy, stateHash: 0, child: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })));

      openPushRoute(context, {'type': 'comment', 'metadata': meta('/post/p1')});
      openPushRoute(context, {'metadata': meta('/user/u1')});

      expect(spy.pushed.map((r) => r.routeName), [PostRoute.name, UserProfileRoute.name]);
    });

    testWidgets('hors liste blanche : rien n\'est poussé', (tester) async {
      final spy = _SpyRouter();
      late BuildContext context;
      await tester.pumpWidget(StackRouterScope(controller: spy, stateHash: 0, child: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })));

      openPushRoute(context, {'metadata': meta('/chat/x')});
      openPushRoute(context, const {});

      expect(spy.pushed, isEmpty);
    });

    testWidgets('contexte démonté (app fermée entre-temps) : sans effet, sans exception', (tester) async {
      final spy = _SpyRouter();
      late BuildContext context;
      await tester.pumpWidget(StackRouterScope(controller: spy, stateHash: 0, child: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })));
      await tester.pumpWidget(const SizedBox());

      openPushRoute(context, {'metadata': meta('/post/p1')});

      expect(spy.pushed, isEmpty);
    });
  });
}
