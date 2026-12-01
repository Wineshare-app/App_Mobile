import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/config/notifications.config.dart';
import 'package:wineshare/routes/app_router.gr.dart';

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

String _meta(String route) => jsonEncode({'route': route, 'notificationId': 'n1'});

void main() {
  final config = initNotificationPush();
  late _SpyRouter spy;
  late BuildContext context;

  setUp(() => spy = _SpyRouter());

  Future<void> mount(WidgetTester tester) => tester.pumpWidget(StackRouterScope(
        controller: spy,
        stateHash: 0,
        child: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        }),
      ));

  RemoteMessage message(Map<String, dynamic> data) => RemoteMessage(data: data);

  NotificationResponse tap(String? payload) => NotificationResponse(notificationResponseType: NotificationResponseType.selectedNotification, payload: payload);

  group('app en arrière-plan ou fermée (onMessageBackground : onMessageOpenedApp et getInitialMessage du skeleton)', () {
    testWidgets('un j\'aime ouvre la publication', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'type': 'like', 'metadata': _meta('/post/p1')}));

      final route = spy.pushed.single as PostRoute;
      expect(route.rawPathParams, {'id': 'p1'});
      expect(route.args!.openComments, isFalse);
    });

    testWidgets('un commentaire ouvre la publication sur ses commentaires', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'type': 'comment', 'metadata': _meta('/post/p1')}));

      expect((spy.pushed.single as PostRoute).args!.openComments, isTrue);
    });

    testWidgets('évènement', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'type': 'event_updated', 'metadata': _meta('/event/ev1')}));

      expect(spy.pushed.single.routeName, EventRoute.name);
    });

    testWidgets('payload non fiable : route hors liste blanche, JSON cassé, pas de metadata, push de chat existant → rien', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'metadata': _meta('/auth/login')}));
      config.onMessageBackground!(context, null, message({'metadata': _meta('https://evil.example/post/p1')}));
      config.onMessageBackground!(context, null, message({'metadata': '{pas du json'}));
      config.onMessageBackground!(context, null, message({'type': 'friend_request', 'metadata': jsonEncode({'uid': 'u1'})}));
      config.onMessageBackground!(context, null, message(const {}));

      expect(spy.pushed, isEmpty);
    });
  });

  group('app au premier plan (onSelectNotification : tap sur la notification locale, payload = data du push)', () {
    testWidgets('ouvre la destination', (tester) async {
      await mount(tester);

      config.onSelectNotification!(context, null, tap(jsonEncode({'type': 'like', 'metadata': _meta('/user/u1')})));

      expect(spy.pushed.single.routeName, UserProfileRoute.name);
    });

    testWidgets('payload vide, absent, illisible, ni objet, hostile → rien', (tester) async {
      await mount(tester);

      config.onSelectNotification!(context, null, tap(null));
      config.onSelectNotification!(context, null, tap(''));
      config.onSelectNotification!(context, null, tap('pas du json'));
      config.onSelectNotification!(context, null, tap('["/post/p1"]'));
      config.onSelectNotification!(context, null, tap(jsonEncode({'metadata': _meta('/chat/x')})));

      expect(spy.pushed, isEmpty);
    });
  });
}
