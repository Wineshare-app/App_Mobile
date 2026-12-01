import 'package:commun/commun.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const labels = WsCommentsLabels(
  title: 'Commentaires', hint: 'Commentaire...', emptyTitle: 'Aucun commentaire', emptyMessage: 'Soyez le premier.',
  actionsTitle: 'Que souhaitez-vous faire ?', edit: 'Modifier', delete: 'Supprimer', editing: 'Modification',
  deleteTitle: 'Supprimer ce commentaire ?', deleteMessage: 'Cette action est définitive.', deleteConfirm: 'Oui, supprimer', cancel: 'Annuler',
);
final comments = [
  CommentModel(id: 'c1', sender: const PostAuthor(id: 'u1', firstname: 'David', lastname: 'Lee'), commentary: 'Super !', note: 3, sendAt: DateTime.now().subtract(const Duration(minutes: 20))),
  CommentModel(id: 'c2', sender: const PostAuthor(id: 'blocked', firstname: 'Bad', lastname: 'Guy'), commentary: 'masqué'),
];

Future<void> open(WidgetTester tester, {required Future<void> Function(String, double?, CommentReplyTo?) onSend, bool canInteract = true, VoidCallback? onRequireLogin}) async {
  await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
    onPressed: () => showWsCommentsSheet(context, comments: Stream.value(comments), labels: labels, blockedIds: {'blocked'}, canInteract: canInteract, onSend: onSend, onMore: (_) {}, onRequireLogin: onRequireLogin),
    child: const Text('open')))))));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('liste : note, temps, bloqués masqués ; envoi avec note', (tester) async {
    final sent = <(String, double?, CommentReplyTo?)>[];
    await open(tester, onSend: (t, n, r) async => sent.add((t, n, r)));
    expect(find.text('David Lee'), findsOneWidget);
    expect(find.text('Il y a 20 min'), findsOneWidget);
    expect(find.text('masqué'), findsNothing);
    await tester.tap(find.descendant(of: find.byKey(const Key('comment-note')), matching: find.byIcon(WsGlyphs.starRoundedFilled)).at(3)); // 4/5 dans la rangée de saisie
    await tester.enterText(find.byType(TextField), 'Bravo');
    await tester.pump();
    await tester.tap(find.byIcon(WsGlyphs.send));
    await tester.pumpAndSettle();
    expect(sent.single, ('Bravo', 4.0, null));
  });

  testWidgets('répondre : chip @David Lee, pas d\'étoiles, replyTo transmis', (tester) async {
    final sent = <(String, double?, CommentReplyTo?)>[];
    await open(tester, onSend: (t, n, r) async => sent.add((t, n, r)));
    await tester.tap(find.byIcon(WsGlyphs.undoArrow));
    await tester.pumpAndSettle();
    expect(find.text('@David Lee'), findsOneWidget);
    expect(find.byType(WsStarRating), findsOneWidget); // celle du commentaire de David seulement
    await tester.enterText(find.byType(TextField), 'Merci');
    await tester.pump();
    await tester.tap(find.byIcon(WsGlyphs.send));
    await tester.pumpAndSettle();
    expect(sent.single.$3!.commentId, 'c1');
    expect(sent.single.$2, isNull);
  });

  testWidgets('le clavier démarre en majuscule dans le champ', (tester) async {
    await open(tester, onSend: (_, _, _) async {});
    expect(tester.widget<TextField>(find.byType(TextField)).textCapitalization, TextCapitalization.sentences);
  });

  testWidgets('connecté : l\'avion est désactivé tant que le champ est vide, actif dès qu\'on écrit', (tester) async {
    await open(tester, onSend: (_, _, _) async {});
    IconButton send() => tester.widget<IconButton>(find.widgetWithIcon(IconButton, WsGlyphs.send));
    expect(send().onPressed, isNull);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(send().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Bravo');
    await tester.pump();
    expect(send().onPressed, isNotNull);
  });

  testWidgets('invité : envoyer → onRequireLogin', (tester) async {
    var asked = false;
    await open(tester, onSend: (_, _, _) async {}, canInteract: false, onRequireLogin: () => asked = true);
    await tester.tap(find.byIcon(WsGlyphs.send));
    expect(asked, isTrue);
  });

  testWidgets('onSenderTap : tap sur le nom transmet le sender', (tester) async {
    PostAuthor? tapped;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () => showWsCommentsSheet(context, comments: Stream.value(comments), labels: labels, blockedIds: {'blocked'}, canInteract: true, onSend: (_, _, _) async {}, onMore: (_) {}, onSenderTap: (s) => tapped = s),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('David Lee'));
    expect(tapped?.id, 'u1');
  });

  testWidgets('blockedIdsListenable : émettre un nouvel ensemble masque en direct', (tester) async {
    final notifier = ValueNotifier<Set<String>>(const {});
    addTearDown(notifier.dispose);
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () => showWsCommentsSheet(context, comments: Stream.value(comments), labels: labels, blockedIdsListenable: notifier, canInteract: true, onSend: (_, _, _) async {}, onMore: (_) {}),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('masqué'), findsOneWidget);
    notifier.value = {'blocked'};
    await tester.pump();
    expect(find.text('masqué'), findsNothing);
  });

  group('actions sur ses propres commentaires', () {
    const me = PostAuthor(id: 'me', firstname: 'Moi', lastname: 'Même');
    final mine = CommentModel(id: 'm1', sender: me, commentary: 'Mon avis', note: 3);
    final myReply = CommentModel(id: 'm2', sender: me, commentary: 'Ma réponse', metadata: {'replyTo': const CommentReplyTo(commentId: 'c1', name: 'David Lee').toJson()});
    final other = comments.first; // u1, David Lee

    final sent = <(String, double?, CommentReplyTo?)>[];
    final edited = <(String, String, double?)>[];
    final deleted = <String>[];
    final more = <String>[];
    setUp(() {
      sent.clear();
      edited.clear();
      deleted.clear();
      more.clear();
    });

    Future<void> openOwn(WidgetTester tester, List<CommentModel> list, {String? currentUserId = 'me'}) async {
      await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () => showWsCommentsSheet(
          context,
          comments: Stream.value(list),
          labels: labels,
          canInteract: true,
          onSend: (t, n, r) async => sent.add((t, n, r)),
          onMore: (c) => more.add(c.id),
          currentUserId: currentUserId,
          onEdit: (c, t, n) async => edited.add((c.id, t, n)),
          onDelete: (c) async => deleted.add(c.id),
        ),
        child: const Text('open')))))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    int filledStars(WidgetTester tester) => tester
        .widgetList<Icon>(find.descendant(of: find.byKey(const Key('comment-note')), matching: find.byType(Icon)))
        .where((i) => i.color == WsColor.star)
        .length;

    Future<void> startEdit(WidgetTester tester, {int moreIndex = 0}) async {
      await tester.tap(find.byIcon(WsGlyphs.more).at(moreIndex));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
    }

    testWidgets('une seule note par post : pas d\'étoiles pour un nouveau commentaire si on a déjà noté, de retour après suppression', (tester) async {
      final ctrl = StreamController<List<CommentModel>>();
      addTearDown(ctrl.close);
      await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () => showWsCommentsSheet(context, comments: ctrl.stream, labels: labels, canInteract: true, onSend: (t, n, r) async => sent.add((t, n, r)), onMore: (_) {}, currentUserId: 'me', onEdit: (c, t, n) async {}, onDelete: (c) async {}),
        child: const Text('open')))))));
      await tester.tap(find.text('open'));
      ctrl.add([mine]);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comment-note')), findsNothing);
      await tester.enterText(find.byType(TextField), 'Deuxième');
      await tester.pump();
      await tester.tap(find.byIcon(WsGlyphs.send));
      await tester.pumpAndSettle();
      expect(sent.single, ('Deuxième', null, null));
      ctrl.add([other]);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comment-note')), findsOneWidget);
    });

    testWidgets('une seule note : étoile touchée avant l\'arrivée du flux (déjà noté) → envoi sans note', (tester) async {
      final ctrl = StreamController<List<CommentModel>>();
      addTearDown(ctrl.close);
      await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () => showWsCommentsSheet(context, comments: ctrl.stream, labels: labels, canInteract: true, onSend: (t, n, r) async => sent.add((t, n, r)), onMore: (_) {}, currentUserId: 'me', onEdit: (c, t, n) async {}, onDelete: (c) async {}),
        child: const Text('open')))))));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1)); // flux en attente : un spinner tourne, pas de pumpAndSettle
      await tester.tap(find.descendant(of: find.byKey(const Key('comment-note')), matching: find.byIcon(WsGlyphs.starRoundedFilled)).at(3));
      await tester.pump();
      ctrl.add([mine]);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comment-note')), findsNothing);
      await tester.enterText(find.byType(TextField), 'Deuxième');
      await tester.pump();
      await tester.tap(find.byIcon(WsGlyphs.send));
      await tester.pumpAndSettle();
      expect(sent.single.$2, isNull);
    });

    testWidgets('une seule note : éditer son commentaire noté garde les étoiles, éditer un racine non noté les masque', (tester) async {
      final unrated = CommentModel(id: 'm3', sender: me, commentary: 'Sans note');
      await openOwn(tester, [mine, unrated]);
      await startEdit(tester, moreIndex: 0);
      expect(find.byKey(const Key('comment-note')), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(InputChip), matching: find.byIcon(Icons.clear)));
      await tester.pumpAndSettle();
      await startEdit(tester, moreIndex: 1);
      expect(find.byKey(const Key('comment-note')), findsNothing);
    });

    testWidgets('« ⋯ » d\'un autre : onMore, pas de feuille Modifier / Supprimer', (tester) async {
      await openOwn(tester, [other]);
      await tester.tap(find.byIcon(WsGlyphs.more));
      await tester.pumpAndSettle();
      expect(more, ['c1']);
      expect(find.text('Modifier'), findsNothing);
    });

    testWidgets('« ⋯ » du sien : feuille Modifier / Supprimer, onMore non appelé', (tester) async {
      await openOwn(tester, [mine]);
      await tester.tap(find.byIcon(WsGlyphs.more));
      await tester.pumpAndSettle();
      expect(find.text('Que souhaitez-vous faire ?'), findsOneWidget);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Supprimer'), findsOneWidget);
      expect(more, isEmpty);
    });

    testWidgets('sans uid (invité) : « ⋯ » du même auteur reste onMore', (tester) async {
      await openOwn(tester, [mine], currentUserId: null);
      await tester.tap(find.byIcon(WsGlyphs.more));
      await tester.pumpAndSettle();
      expect(more, ['m1']);
      expect(find.text('Modifier'), findsNothing);
    });

    testWidgets('Modifier : texte et étoiles préremplis, puce ; envoi = onEdit (pas onSend), puis retour à la saisie', (tester) async {
      await openOwn(tester, [mine]);
      await startEdit(tester);
      expect(find.widgetWithText(InputChip, 'Modification'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Mon avis');
      expect(filledStars(tester), 3);
      await tester.enterText(find.byType(TextField), 'Mon avis corrigé');
      await tester.tap(find.descendant(of: find.byKey(const Key('comment-note')), matching: find.byIcon(WsGlyphs.starRoundedFilled)).at(4)); // 5/5
      await tester.tap(find.byIcon(WsGlyphs.send));
      await tester.pumpAndSettle();
      expect(edited.single, ('m1', 'Mon avis corrigé', 5.0));
      expect(sent, isEmpty);
      expect(find.byType(InputChip), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      expect(filledStars(tester), 0);
    });

    testWidgets('Modifier une réponse : pas d\'étoiles, note transmise à null', (tester) async {
      await openOwn(tester, [myReply]);
      await startEdit(tester);
      expect(find.byKey(const Key('comment-note')), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Ma réponse');
      await tester.enterText(find.byType(TextField), 'Ma réponse corrigée');
      await tester.tap(find.byIcon(WsGlyphs.send));
      await tester.pumpAndSettle();
      expect(edited.single, ('m2', 'Ma réponse corrigée', null));
    });

    testWidgets('Modifier : retoucher l\'étoile active ne vide pas la note (rien ne serait enregistré)', (tester) async {
      await openOwn(tester, [mine]);
      await startEdit(tester);
      await tester.tap(find.descendant(of: find.byKey(const Key('comment-note')), matching: find.byIcon(WsGlyphs.starRoundedFilled)).at(2)); // 3/5 déjà actif
      await tester.pump();
      expect(filledStars(tester), 3);
    });

    testWidgets('annuler l\'édition : la puce vide le champ, rien n\'est envoyé', (tester) async {
      await openOwn(tester, [mine]);
      await startEdit(tester);
      await tester.tap(find.descendant(of: find.byType(InputChip), matching: find.byIcon(Icons.clear)));
      await tester.pumpAndSettle();
      expect(find.byType(InputChip), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      expect(edited, isEmpty);
      expect(sent, isEmpty);
    });

    testWidgets('répondre pendant une édition : quitte l\'édition, champ vidé, puce @Nom', (tester) async {
      await openOwn(tester, [mine, other]);
      await startEdit(tester);
      await tester.tap(find.byIcon(WsGlyphs.undoArrow).last);
      await tester.pumpAndSettle();
      expect(find.text('Modification'), findsNothing);
      expect(find.text('@David Lee'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    testWidgets('Supprimer : confirmation puis onDelete', (tester) async {
      await openOwn(tester, [mine]);
      await tester.tap(find.byIcon(WsGlyphs.more));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer ce commentaire ?'), findsOneWidget);
      expect(deleted, isEmpty);
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pumpAndSettle();
      expect(deleted, ['m1']);
    });

    testWidgets('Supprimer refusé (Annuler) : onDelete non appelé', (tester) async {
      await openOwn(tester, [mine]);
      await tester.tap(find.byIcon(WsGlyphs.more));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(deleted, isEmpty);
    });

    testWidgets('supprimer le commentaire en cours d\'édition quitte l\'édition', (tester) async {
      await openOwn(tester, [mine]);
      await startEdit(tester);
      await tester.tap(find.byIcon(WsGlyphs.more));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pumpAndSettle();
      expect(deleted, ['m1']);
      expect(find.text('Modification'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });
  });
}
