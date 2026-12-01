import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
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
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/notification_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/view/page/notifications/notifications_page.dart';
import 'package:wineshare/view/widget/pill_action.dart';

const _me = 'me';
final _now = DateTime.now();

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

/// Suppression en échec (règle refusée, réseau coupé).
class _FailingDelete extends NotificationRepository {
  _FailingDelete(super.db);
  @override
  Future<void> delete(String uid, String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200)); // le refus vient du serveur, après au moins une image
    throw StateError('permission-denied');
  }
}

/// Écriture « lu » refusée, comme avec des règles Firestore pas encore déployées.
class _CountingMarkRead extends NotificationRepository {
  int calls = 0;
  _CountingMarkRead(super.db);
  @override
  Future<void> markRead(String uid, Iterable<String> ids) async {
    calls++;
    throw StateError('permission-denied');
  }
}

Map<String, dynamic> _doc(String type, {String title = 'Arnaud Doe', String body = '', Duration ago = const Duration(minutes: 25), bool isRead = false, Map<String, dynamic> extra = const {}}) => {
      'type': type,
      'title': title,
      'body': body,
      'avatarUrl': null,
      'route': '/post/p1',
      'actorId': 'arnaud',
      'sendAt': Timestamp.fromDate(_now.subtract(ago)),
      'isRead': isRead,
      ...extra,
    };

void main() {
  late FakeFirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> col() => db.collection('users').doc(_me).collection('notifications');
  Future<Set<String>> ids() async => {for (final d in (await col().get()).docs) d.id};

  Future<_SpyRouter> pump(WidgetTester tester, {NotificationRepository? repo, FriendRepository? friends, Stream<List<AppNotification>>? stream, bool settle = true}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final spy = _SpyRouter();
    await tester.pumpWidget(StackRouterScope(
      controller: spy,
      stateHash: 0,
      child: ProviderScope(
        overrides: [
          // `userProvider` (core) exige GetIt ; lu par NetworkActions pour le prénom des pushs.
          userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
          myUidProvider.overrideWithValue(_me),
          notificationRepositoryProvider.overrideWithValue(repo ?? NotificationRepository(db)),
          friendRepositoryProvider.overrideWithValue(friends ?? FriendRepository(db)),
          if (stream != null) notificationsProvider.overrideWith((ref) => stream),
        ],
        child: MaterialApp(builder: EasyLoading.init(), home: const NotificationsPage()),
      ),
    ));
    settle ? await tester.pumpAndSettle() : await tester.pump(); // chargement : l'indicateur ne se stabilise jamais
    return spy;
  }

  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  setUp(() => db = FakeFirebaseFirestore());

  testWidgets('liste : nom, ancienneté, phrase, extrait entre guillemets, la plus récente en tête', (tester) async {
    await col().doc('like-p1-arnaud').set(_doc('like', body: 'a aimé votre publication.', ago: const Duration(hours: 3)));
    await col().doc('comment-c1').set(_doc('comment', body: 'a laissé un commentaire.', extra: {'excerpt': 'Lorem ipsum dolor'}));
    await pump(tester);

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('a laissé un commentaire.'), findsOneWidget);
    expect(find.text('a aimé votre publication.'), findsOneWidget);
    expect(find.text('25min'), findsOneWidget);
    expect(find.text('3h'), findsOneWidget);
    expect(find.text('“Lorem ipsum dolor”'), findsOneWidget);
    expect(tester.getTopLeft(find.text('a laissé un commentaire.')).dy, lessThan(tester.getTopLeft(find.text('a aimé votre publication.')).dy));
    expect(find.text('Aucune notification'), findsNothing);
  });

  testWidgets('Accepter / Refuser seulement sur une demande d\'ami', (tester) async {
    await col().doc('like-p1-arnaud').set(_doc('like', body: 'a aimé votre publication.'));
    await pump(tester);
    expect(find.byType(PillAction), findsNothing);

    await col().doc('friend_request-a_me').set(_doc('friend_request', body: 'vous a envoyé une demande d\'ami.', ago: const Duration(minutes: 5), extra: {'route': '/user/arnaud'}));
    await tester.pumpAndSettle();

    expect(find.text('Accepter'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
    expect(find.byType(PillAction), findsNWidgets(2));
  });

  testWidgets('état vide p-012 : « Aucune notification » / « Vous êtes à jour ! »', (tester) async {
    await pump(tester);

    expect(find.text('Aucune notification'), findsOneWidget);
    expect(find.text('Vous êtes à jour !'), findsOneWidget);
    expect(find.byType(Dismissible), findsNothing);
  });

  testWidgets('lecture en erreur : message et « Réessayer »', (tester) async {
    await pump(tester, stream: Stream.error(StateError('réseau')));

    expect(find.text('Impossible de charger les notifications'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  group('ouvrir la page marque tout comme lu', () {
    testWidgets('par lot, et la liste garde toutes les cartes', (tester) async {
      await col().doc('a').set(_doc('like', body: 'a aimé votre publication.'));
      await col().doc('b').set(_doc('like', body: 'a aimé votre publication.', ago: const Duration(hours: 2)));
      await col().doc('c').set(_doc('like', body: 'a aimé votre publication.', ago: const Duration(hours: 5), isRead: true));
      await pump(tester);

      for (final d in (await col().get()).docs) {
        expect(d.get('isRead'), isTrue, reason: d.id);
      }
      expect(find.byType(Dismissible), findsNWidgets(3));
    });

    testWidgets('une notification qui arrive page ouverte est marquée à son tour', (tester) async {
      await pump(tester);
      await col().doc('late').set(_doc('like', body: 'a aimé votre publication.'));
      await tester.pumpAndSettle();

      expect((await col().doc('late').get()).get('isRead'), isTrue);
    });

    testWidgets('écriture refusée : une seule tentative par notification, pas de boucle', (tester) async {
      // Avec Firestore, un refus annule le cache local : le flux réémet la même liste non lue.
      final flux = StreamController<List<AppNotification>>();
      addTearDown(flux.close);
      const unread = AppNotification(id: 'a', type: 'like', title: 'Arnaud Doe', body: 'a aimé votre publication.');
      final repo = _CountingMarkRead(db);
      await pump(tester, repo: repo, stream: flux.stream, settle: false);

      flux.add([unread]);
      await tester.pumpAndSettle();
      flux.add([unread]); // réémission après le refus
      await tester.pumpAndSettle();

      expect(repo.calls, 1);
      expect(find.byType(Dismissible), findsOneWidget); // la carte reste affichée
    });
  });

  group('suppression par glissement vers la gauche (p-011)', () {
    testWidgets('supprime le document, sans confirmation', (tester) async {
      await col().doc('a').set(_doc('like', title: 'Arnaud Doe', body: 'a aimé votre publication.'));
      await col().doc('b').set(_doc('like', title: 'Anna C.', body: 'a aimé votre publication.', ago: const Duration(hours: 2)));
      await pump(tester);

      await tester.drag(find.text('Arnaud Doe'), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(await ids(), {'b'});
      expect(find.text('Arnaud Doe'), findsNothing);
      expect(find.text('Anna C.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('suppression en échec : la carte revient', (tester) async {
      await col().doc('a').set(_doc('like', body: 'a aimé votre publication.'));
      await pump(tester, repo: _FailingDelete(db));

      await tester.drag(find.text('Arnaud Doe'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Arnaud Doe'), findsNothing); // retirée tout de suite, avant la réponse du serveur
      await tester.pump(const Duration(milliseconds: 300)); // le refus arrive
      await tester.pumpAndSettle();

      expect(await ids(), {'a'});
      expect(find.text('Arnaud Doe'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3)); // toast d'erreur
    });
  });

  group('demande d\'ami', () {
    Future<void> seed() async {
      await db.collection('friendships').doc('arnaud_me').set({'participants': ['arnaud', _me], 'from': 'arnaud', 'to': _me, 'status': 'pending', 'sentAt': Timestamp.now()});
      await col().doc('friend_request-arnaud_me').set(_doc('friend_request', body: 'vous a envoyé une demande d\'ami.', extra: {'route': '/user/arnaud'}));
    }

    testWidgets('Accepter : amitié acceptée, la carte disparaît', (tester) async {
      await seed();
      await pump(tester);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();

      expect((await db.collection('friendships').doc('arnaud_me').get()).get('status'), 'accepted');
      expect(await ids(), isEmpty);
      expect(find.text('Aucune notification'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3)); // toast « Vous êtes maintenant amis »
    });

    testWidgets('Refuser : la fonction serveur est appelée avec l\'expéditeur (elle supprime la demande et le notifie), la carte disparaît', (tester) async {
      await seed();
      final declined = <String>[];
      // Le serveur supprime la demande ; ici, le double en fait autant sur la base factice.
      await pump(tester, friends: FriendRepository(db, (uid) async {
        declined.add(uid);
        await db.collection('friendships').doc('arnaud_me').delete();
      }));

      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();

      expect(declined, ['arnaud']);
      expect((await db.collection('friendships').doc('arnaud_me').get()).exists, isFalse);
      expect(await ids(), isEmpty);
    });

    testWidgets('Refuser en échec (réseau, fonction non déployée) : la carte reste, la demande aussi', (tester) async {
      await seed();
      await pump(tester, friends: FriendRepository(db, (_) => Future.error(StateError('unavailable'))));

      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();

      expect((await db.collection('friendships').doc('arnaud_me').get()).exists, isTrue);
      expect(await ids(), {'friend_request-arnaud_me'});
      await tester.pump(const Duration(seconds: 3)); // toast d'erreur
    });

    testWidgets('invitation annulée entre-temps : Accepter retire quand même la carte', (tester) async {
      await seed();
      await pump(tester);
      await db.collection('friendships').doc('arnaud_me').delete();

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();

      expect(await ids(), isEmpty);
      await tester.pump(const Duration(seconds: 3)); // toast « Cette invitation n'existe plus »
    });

    testWidgets('sans actorId : la carte s\'affiche, sans boutons', (tester) async {
      await col().doc('x').set(_doc('friend_request', body: 'vous a envoyé une demande d\'ami.')..remove('actorId'));
      await pump(tester);

      expect(find.text('vous a envoyé une demande d\'ami.'), findsOneWidget);
      expect(find.byType(PillAction), findsNothing);
    });
  });

  group('tap sur une carte : destination validée par la liste blanche', () {
    testWidgets('j\'aime → la publication', (tester) async {
      await col().doc('a').set(_doc('like', body: 'a aimé votre publication.'));
      final spy = await pump(tester);

      await tester.tap(find.text('a aimé votre publication.'));

      final route = spy.pushed.single as PostRoute;
      expect(route.rawPathParams, {'id': 'p1'});
      expect(route.args!.openComments, isFalse);
    });

    testWidgets('commentaire et réponse → la publication, feuille de commentaires ouverte', (tester) async {
      await col().doc('c').set(_doc('comment', body: 'a laissé un commentaire.', extra: {'excerpt': 'Bravo'}));
      await col().doc('r').set(_doc('reply', body: 'a répondu à votre commentaire.', ago: const Duration(hours: 1), extra: {'excerpt': 'Merci'}));
      final spy = await pump(tester);

      await tester.tap(find.text('a laissé un commentaire.'));
      await tester.tap(find.text('a répondu à votre commentaire.'));

      expect(spy.pushed.map((r) => (r as PostRoute).args!.openComments), [true, true]);
    });

    testWidgets('demande d\'ami, évènement, établissement', (tester) async {
      await col().doc('f').set(_doc('friend_request', body: 'demande', extra: {'route': '/user/arnaud'}));
      await col().doc('e').set(_doc('event_updated', title: 'Le Barav', body: 'évènement modifié', ago: const Duration(hours: 1), extra: {'route': '/event/ev1'}));
      await col().doc('s').set(_doc('like', title: 'Cave', body: 'établissement', ago: const Duration(hours: 2), extra: {'route': '/establishment/es1'}));
      final spy = await pump(tester);

      await tester.tap(find.text('demande'));
      await tester.tap(find.text('évènement modifié'));
      await tester.tap(find.text('établissement'));

      expect(spy.pushed.map((r) => r.routeName), [UserProfileRoute.name, EventRoute.name, EstablishmentRoute.name]);
    });

    testWidgets('sans route, route hors liste blanche ou au format skeleton : le tap ne fait rien', (tester) async {
      await col().doc('a').set(_doc('like', body: 'sans route')..remove('route'));
      await col().doc('b').set(_doc('like', body: 'route interdite', ago: const Duration(hours: 1), extra: {'route': '/chat/x'}));
      await col().doc('c').set({'title': 'Skeleton', 'body': 'format skeleton', 'sender': {'id': 'x'}, 'metadata': {'a': 1}, 'sendAt': Timestamp.fromDate(_now.subtract(const Duration(hours: 2)))});
      final spy = await pump(tester);

      await tester.tap(find.text('sans route'));
      await tester.tap(find.text('route interdite'));
      await tester.tap(find.text('format skeleton'));

      expect(spy.pushed, isEmpty);
    });
  });
}
