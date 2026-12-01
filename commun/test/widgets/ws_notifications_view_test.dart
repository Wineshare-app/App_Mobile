import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

import 'ws_notifications_support.dart';

/// Hôte : la vue ne connaît ni fournisseur ni routeur, tout passe par les paramètres et les rappels
/// (le `ProviderScope` n'est là que pour le bouton retour de Kosmos).
class _Host {
  final data = ValueNotifier<Notifications>(const AsyncValue.loading());
  final marked = <List<String>>[];
  final deleted = <String>[];
  final tapped = <String>[];
  var backs = 0, retries = 0, deleteFailures = 0;
  Future<void> Function(AppNotification) onDelete = (_) async {};
  Future<void> Function(List<String>)? onMarkRead;
  Widget? Function(AppNotification, Future<void> Function())? footerBuilder;

  Future<void> pump(WidgetTester tester, Notifications initial) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    data.value = initial;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(
      home: ValueListenableBuilder<Notifications>(
        valueListenable: data,
        builder: (_, value, _) => WsNotificationsView(
          notifications: value,
          labels: testLabels,
          onBack: () => backs++,
          onRetry: () => retries++,
          onTap: (n) => tapped.add(n.id),
          onMarkRead: (ids) async {
            marked.add(ids);
            await onMarkRead?.call(ids);
          },
          onDelete: (n) async {
            deleted.add(n.id);
            await onDelete(n);
          },
          onDeleteFailed: () => deleteFailures++,
          footerBuilder: footerBuilder,
        ),
      ),
    )));
    await tester.pump();
  }
}

void main() {
  testWidgets('liste : nom, ancienneté, phrase, extrait entre guillemets, ordre du flux conservé', (tester) async {
    final h = _Host();
    await h.pump(tester, AsyncValue.data([
      notif('c1', type: 'comment', body: 'a laissé un commentaire.', excerpt: 'Lorem ipsum dolor'),
      notif('l1', body: 'a aimé votre publication.', ago: const Duration(hours: 3)),
    ]));

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('a laissé un commentaire.'), findsOneWidget);
    expect(find.text('a aimé votre publication.'), findsOneWidget);
    expect(find.text('25min'), findsOneWidget);
    expect(find.text('3h'), findsOneWidget);
    expect(find.text('“Lorem ipsum dolor”'), findsOneWidget);
    expect(tester.getTopLeft(find.text('a laissé un commentaire.')).dy, lessThan(tester.getTopLeft(find.text('a aimé votre publication.')).dy));
    expect(find.text('Aucune notification'), findsNothing);
  });

  testWidgets('chargement : indicateur', (tester) async {
    final h = _Host();
    await h.pump(tester, const AsyncValue.loading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('en-tête : titre fourni, retour appelle onBack', (tester) async {
    final h = _Host();
    await h.pump(tester, const AsyncValue.data([]));

    await tester.tap(find.byType(ButtonBack));

    expect(find.text('Notifications'), findsOneWidget);
    expect(h.backs, 1);
  });

  testWidgets('état vide p-012 : titre et message fournis', (tester) async {
    final h = _Host();
    await h.pump(tester, const AsyncValue.data([]));

    expect(find.text('Aucune notification'), findsOneWidget);
    expect(find.text('Vous êtes à jour !'), findsOneWidget);
    expect(find.byType(Dismissible), findsNothing);
  });

  testWidgets('lecture en erreur : message et « Réessayer » qui appelle onRetry', (tester) async {
    final h = _Host();
    await h.pump(tester, AsyncValue.error(StateError('réseau'), StackTrace.empty));

    expect(find.text('Impossible de charger les notifications'), findsOneWidget);
    expect(find.text('Vérifiez votre connexion.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    expect(h.retries, 1);
  });

  testWidgets('tap sur une carte : onTap avec la notification', (tester) async {
    final h = _Host();
    await h.pump(tester, AsyncValue.data([notif('a'), notif('b', body: 'a laissé un commentaire.', ago: const Duration(hours: 1))]));

    await tester.tap(find.text('a laissé un commentaire.'));

    expect(h.tapped, ['b']);
  });

  group('marquage lu', () {
    testWidgets('à l\'ouverture : les non lues seulement, en un appel, et la liste garde toutes les cartes', (tester) async {
      final h = _Host();
      await h.pump(tester, AsyncValue.data([notif('a'), notif('b'), notif('c', isRead: true)]));

      expect(h.marked, [['a', 'b']]);
      expect(find.byType(Dismissible), findsNWidgets(3));
    });

    testWidgets('tout est déjà lu : onMarkRead n\'est pas appelé', (tester) async {
      final h = _Host();
      await h.pump(tester, AsyncValue.data([notif('a', isRead: true)]));

      expect(h.marked, isEmpty);
    });

    testWidgets('une notification qui arrive page ouverte est marquée à son tour, une seule fois', (tester) async {
      final h = _Host();
      await h.pump(tester, const AsyncValue.data([]));

      h.data.value = AsyncValue.data([notif('late')]);
      await tester.pump();
      h.data.value = AsyncValue.data([notif('late'), notif('later')]);
      await tester.pump();

      expect(h.marked, [['late'], ['later']]);
    });

    testWidgets('écriture refusée : une seule tentative par notification, pas de boucle', (tester) async {
      // Avec Firestore, un refus annule le cache local : le flux réémet la même liste non lue.
      final h = _Host()..onMarkRead = (_) async => throw StateError('permission-denied');
      final unread = notif('a');
      await h.pump(tester, AsyncValue.data([unread]));
      await tester.pump();

      h.data.value = AsyncValue.data([unread]); // réémission après le refus
      await tester.pump();

      expect(h.marked, [['a']]);
      expect(find.byType(Dismissible), findsOneWidget); // la carte reste affichée
    });
  });

  group('suppression par glissement vers la gauche (p-011)', () {
    testWidgets('appelle onDelete et retire la carte tout de suite, sans confirmation', (tester) async {
      final h = _Host();
      await h.pump(tester, AsyncValue.data([notif('a'), notif('b', title: 'Anna C.', ago: const Duration(hours: 2))]));

      await tester.drag(find.text('Arnaud Doe'), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(h.deleted, ['a']);
      expect(find.text('Arnaud Doe'), findsNothing);
      expect(find.text('Anna C.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('le glissement révèle la corbeille rouge', (tester) async {
      final h = _Host();
      await h.pump(tester, AsyncValue.data([notif('a')]));

      final gesture = await tester.startGesture(tester.getCenter(find.text('Arnaud Doe')));
      await gesture.moveBy(const Offset(-60, 0)); // dépasse la tolérance du geste
      await gesture.moveBy(const Offset(-60, 0));
      await tester.pump();

      expect(find.byIcon(WsGlyphs.trash), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('glisser vers la droite ne supprime pas', (tester) async {
      final h = _Host();
      await h.pump(tester, AsyncValue.data([notif('a')]));

      await tester.drag(find.text('Arnaud Doe'), const Offset(400, 0));
      await tester.pumpAndSettle();

      expect(h.deleted, isEmpty);
      expect(find.text('Arnaud Doe'), findsOneWidget);
    });

    testWidgets('suppression en échec : la carte revient et onDeleteFailed est appelé', (tester) async {
      final h = _Host()
        ..onDelete = (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200)); // le refus vient du serveur, après au moins une image
          throw StateError('permission-denied');
        };
      await h.pump(tester, AsyncValue.data([notif('a')]));

      await tester.drag(find.text('Arnaud Doe'), const Offset(-400, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(h.deleteFailures, 1);
      expect(find.text('Arnaud Doe'), findsOneWidget);
    });
  });

  group('pied de carte (footerBuilder)', () {
    testWidgets('affiché sous la carte quand le constructeur en rend un, absent sinon', (tester) async {
      final h = _Host()..footerBuilder = (n, _) => n.isFriendRequest ? const Text('Accepter') : null;
      await h.pump(tester, AsyncValue.data([notif('a'), notif('f', type: 'friend_request', title: 'Anna C.')]));

      expect(find.text('Accepter'), findsOneWidget);
    });

    testWidgets('remove depuis le pied : la carte part et onDelete est appelé', (tester) async {
      final h = _Host();
      h.footerBuilder = (n, remove) => TextButton(onPressed: remove, child: Text('Retirer ${n.id}'));
      await h.pump(tester, AsyncValue.data([notif('a')]));

      await tester.tap(find.text('Retirer a'));
      await tester.pumpAndSettle();

      expect(h.deleted, ['a']);
      expect(find.text('Arnaud Doe'), findsNothing);
    });
  });
}
