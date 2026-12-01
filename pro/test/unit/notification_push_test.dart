import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/config/notifications.config.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';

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
  final config = initNotificationPush();
  late _SpyRouter spy;
  late BuildContext context;

  setUp(() => spy = _SpyRouter());

  Future<void> mount(WidgetTester tester) => tester.pumpWidget(ProviderScope(
        overrides: [myEstablishmentProvider.overrideWith((_) async => _mine)],
        child: StackRouterScope(
          controller: spy,
          stateHash: 0,
          child: Builder(builder: (c) {
            context = c;
            return const SizedBox();
          }),
        ),
      ));

  RemoteMessage message(Map<String, dynamic> data) => RemoteMessage(data: data);

  NotificationResponse tap(String? payload) => NotificationResponse(notificationResponseType: NotificationResponseType.selectedNotification, payload: payload);

  group('app en arrière-plan ou fermée (onMessageBackground : onMessageOpenedApp et getInitialMessage du skeleton)', () {
    testWidgets('« dégustation publiée chez vous » ouvre l\'aperçu de la fiche', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'type': 'post', 'metadata': _meta('/establishment/le-barav')}));
      await tester.pumpAndSettle();

      expect(spy.pushed.single.routeName, EstablishmentPreviewRoute.name);
    });

    testWidgets('fiche d\'un autre, publication, profil, évènement : rien', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'type': 'post', 'metadata': _meta('/establishment/un-autre')}));
      config.onMessageBackground!(context, null, message({'type': 'reply', 'metadata': _meta('/post/p1')}));
      config.onMessageBackground!(context, null, message({'metadata': _meta('/user/u1')}));
      config.onMessageBackground!(context, null, message({'metadata': _meta('/event/ev1')}));
      await tester.pumpAndSettle();

      expect(spy.pushed, isEmpty);
    });

    testWidgets('payload non fiable : route hors liste blanche, JSON cassé, pas de metadata, push de chat → rien', (tester) async {
      await mount(tester);

      config.onMessageBackground!(context, null, message({'metadata': _meta('/auth/login')}));
      config.onMessageBackground!(context, null, message({'metadata': _meta('https://evil.example/establishment/le-barav')}));
      config.onMessageBackground!(context, null, message({'metadata': '{pas du json'}));
      config.onMessageBackground!(context, null, message({'type': 'message', 'metadata': jsonEncode({'tchatId': 'c1_pro1'})}));
      config.onMessageBackground!(context, null, message(const {}));
      await tester.pumpAndSettle();

      expect(spy.pushed, isEmpty);
    });
  });

  group('app au premier plan (onSelectNotification : tap sur la notification locale, payload = data du push)', () {
    testWidgets('ouvre l\'aperçu de la fiche', (tester) async {
      await mount(tester);

      config.onSelectNotification!(context, null, tap(jsonEncode({'type': 'post', 'metadata': _meta('/establishment/le-barav')})));
      await tester.pumpAndSettle();

      expect(spy.pushed.single.routeName, EstablishmentPreviewRoute.name);
    });

    testWidgets('payload vide, absent, illisible, ni objet, hostile, fiche d\'un autre → rien', (tester) async {
      await mount(tester);

      config.onSelectNotification!(context, null, tap(null));
      config.onSelectNotification!(context, null, tap(''));
      config.onSelectNotification!(context, null, tap('pas du json'));
      config.onSelectNotification!(context, null, tap('["/establishment/le-barav"]'));
      config.onSelectNotification!(context, null, tap(jsonEncode({'metadata': _meta('/chat/x')})));
      config.onSelectNotification!(context, null, tap(jsonEncode({'metadata': _meta('/establishment/un-autre')})));
      await tester.pumpAndSettle();

      expect(spy.pushed, isEmpty);
    });
  });
}
