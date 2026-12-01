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
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/notification_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/notifications/notifications_page.dart';

const _me = 'pro1';
const _mine = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: _me);
final _now = DateTime.now();

/// Routeur espion : retient les routes poussées et les retours (le reste de l'API n'est pas utilisé).
class _SpyRouter implements StackRouter {
  final pushed = <PageRouteInfo>[];
  int pops = 0;
  @override
  StackRouter get root => this;
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route);
    return null;
  }

  @override
  Future<bool> pop<T extends Object?>([T? result]) async {
    pops++;
    return true;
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

/// Carte « dégustation publiée chez vous » telle que le serveur l'écrit : titre et texte viennent de lui.
Map<String, dynamic> _doc({
  String type = 'post',
  String title = 'Arnaud Doe',
  String body = 'a publié une dégustation chez vous.',
  Duration ago = const Duration(minutes: 25),
  bool isRead = false,
  Map<String, dynamic> extra = const {},
}) =>
    {
      'type': type,
      'title': title,
      'body': body,
      'avatarUrl': null,
      'route': '/establishment/le-barav',
      'actorId': 'arnaud',
      'sendAt': Timestamp.fromDate(_now.subtract(ago)),
      'isRead': isRead,
      ...extra,
    };

void main() {
  late FakeFirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> col() => db.collection('users').doc(_me).collection('notifications');
  Future<Set<String>> ids() async => {for (final d in (await col().get()).docs) d.id};

  Future<_SpyRouter> pump(
    WidgetTester tester, {
    NotificationRepository? repo,
    Stream<List<AppNotification>>? stream,
    Future<EstablishmentModel?> Function()? fiche,
  }) async {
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
          myUidProvider.overrideWithValue(_me),
          notificationRepositoryProvider.overrideWithValue(repo ?? NotificationRepository(db)),
          myEstablishmentProvider.overrideWith((_) => (fiche ?? () async => _mine)()),
          if (stream != null) notificationsProvider.overrideWith((ref) => stream),
        ],
        child: MaterialApp(builder: EasyLoading.init(), home: const NotificationsPage()),
      ),
    ));
    await tester.pumpAndSettle();
    return spy;
  }

  setUpAll(() {
    Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );
    // Un tap qui rate sa cible rendrait « rien n'est poussé » vrai pour de mauvaises raisons.
    WidgetController.hitTestWarningShouldBeFatal = true;
  });

  setUp(() => db = FakeFirebaseFirestore());

  // EasyLoading est un singleton : un toast resté affiché recouvrirait les cartes du test suivant.
  tearDown(() => EasyLoading.dismiss(animation: false));

  testWidgets('liste : nom, ancienneté, phrase du serveur, la plus récente en tête', (tester) async {
    await col().doc('post-p1').set(_doc(ago: const Duration(hours: 3)));
    await col().doc('reply-c1').set(_doc(type: 'reply', title: 'Anna C.', body: 'a répondu à votre commentaire.', extra: {'excerpt': 'Merci !', 'route': '/post/p9'}));
    await pump(tester);

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('a publié une dégustation chez vous.'), findsOneWidget);
    expect(find.text('a répondu à votre commentaire.'), findsOneWidget);
    expect(find.text('3h'), findsOneWidget);
    expect(find.text('25min'), findsOneWidget);
    expect(find.text('“Merci !”'), findsOneWidget);
    expect(tester.getTopLeft(find.text('a répondu à votre commentaire.')).dy, lessThan(tester.getTopLeft(find.text('a publié une dégustation chez vous.')).dy));
    expect(find.text('Aucune notification'), findsNothing);
  });

  testWidgets('pas de pied de carte : jamais d\'Accepter / Refuser côté pro', (tester) async {
    await col().doc('friend_request-a_me').set(_doc(type: 'friend_request', body: 'vous a envoyé une demande d\'ami.'));
    await pump(tester);

    expect(find.text('vous a envoyé une demande d\'ami.'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
    expect(find.text('Refuser'), findsNothing);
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
    expect(find.text('Vérifiez votre connexion puis réessayez.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('retour : dépile la page', (tester) async {
    final spy = await pump(tester);

    await tester.tap(find.byType(ButtonBack));

    expect(spy.pops, 1);
  });

  testWidgets('ouvrir la page marque tout comme lu, la liste garde toutes les cartes', (tester) async {
    await col().doc('a').set(_doc());
    await col().doc('b').set(_doc(ago: const Duration(hours: 2)));
    await col().doc('c').set(_doc(ago: const Duration(hours: 5), isRead: true));
    await pump(tester);

    for (final d in (await col().get()).docs) {
      expect(d.get('isRead'), isTrue, reason: d.id);
    }
    expect(find.byType(Dismissible), findsNWidgets(3));
  });

  group('suppression par glissement vers la gauche (p-011)', () {
    testWidgets('supprime le document, sans confirmation', (tester) async {
      await col().doc('a').set(_doc(title: 'Arnaud Doe'));
      await col().doc('b').set(_doc(title: 'Anna C.', ago: const Duration(hours: 2)));
      await pump(tester);

      await tester.drag(find.text('Arnaud Doe'), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(await ids(), {'b'});
      expect(find.text('Arnaud Doe'), findsNothing);
      expect(find.text('Anna C.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('suppression en échec : la carte revient, toast d\'erreur', (tester) async {
      await col().doc('a').set(_doc());
      await pump(tester, repo: _FailingDelete(db));

      await tester.drag(find.text('Arnaud Doe'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Arnaud Doe'), findsNothing); // retirée tout de suite, avant la réponse du serveur
      await tester.pump(const Duration(milliseconds: 300)); // le refus arrive
      await tester.pumpAndSettle();

      expect(await ids(), {'a'});
      expect(find.text('Arnaud Doe'), findsOneWidget);
      expect(find.text('Suppression impossible, réessayez.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3)); // toast d'erreur
    });
  });

  group('tap sur une carte : seule la fiche du pro est suivie, vers son aperçu', () {
    testWidgets('dégustation publiée chez vous → l\'aperçu de la fiche', (tester) async {
      await col().doc('post-p1').set(_doc());
      final spy = await pump(tester);

      await tester.tap(find.text('a publié une dégustation chez vous.'));
      await tester.pumpAndSettle();

      expect(spy.pushed.single.routeName, EstablishmentPreviewRoute.name);
    });

    testWidgets('fiche pas encore chargée : le tap attend, puis ouvre l\'aperçu', (tester) async {
      await col().doc('post-p1').set(_doc());
      final loading = Completer<EstablishmentModel?>();
      final spy = await pump(tester, fiche: () => loading.future);

      await tester.tap(find.text('a publié une dégustation chez vous.'));
      await tester.pump();
      expect(spy.pushed, isEmpty);

      loading.complete(_mine);
      await tester.pumpAndSettle();

      expect(spy.pushed.single.routeName, EstablishmentPreviewRoute.name);
    });

    testWidgets('fiche d\'un autre, publication, profil, évènement, sans route, route hors liste : le tap ne fait rien', (tester) async {
      await col().doc('a').set(_doc(body: 'fiche d\'un autre', extra: {'route': '/establishment/un-autre'}));
      await col().doc('b').set(_doc(body: 'publication', ago: const Duration(hours: 1), extra: {'route': '/post/p1'}));
      await col().doc('c').set(_doc(body: 'profil', ago: const Duration(hours: 2), extra: {'route': '/user/u1'}));
      await col().doc('d').set(_doc(body: 'évènement', ago: const Duration(hours: 3), extra: {'route': '/event/e1'}));
      await col().doc('e').set(_doc(body: 'sans route', ago: const Duration(hours: 4))..remove('route'));
      await col().doc('f').set(_doc(body: 'route interdite', ago: const Duration(hours: 5), extra: {'route': '/chat/x'}));
      await col().doc('g').set({'title': 'Skeleton', 'body': 'format skeleton', 'sender': {'id': 'x'}, 'metadata': {'a': 1}, 'sendAt': Timestamp.fromDate(_now.subtract(const Duration(hours: 6)))});
      final spy = await pump(tester);

      for (final label in ['fiche d\'un autre', 'publication', 'profil', 'évènement', 'sans route', 'route interdite', 'format skeleton']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(spy.pushed, isEmpty);
    });
  });
}
