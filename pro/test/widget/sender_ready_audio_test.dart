import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/backend/provider/tchat_user_data.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/view/widget/sender_ready_audio.dart';

/// Liste d'utilisateurs du chat sans Firebase : `addUserToList` ajoute l'expéditeur et notifie, comme le vrai.
class _FakeUsers extends ChangeNotifier implements TchatUserData {
  @override
  List<SocialUser> userList = [];
  final adds = <String>[];
  Object? failWith;

  @override
  SocialUser? getById(String id) => userList.where((u) => u.id == id).firstOrNull;

  @override
  Future<void> addUserToList(String id) async {
    adds.add(id);
    if (failWith != null) throw failWith!;
    userList = [...userList, SocialUser(id: id, firstname: 'Anna')];
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const message = MessageModel(tchatId: 't1', senderId: 'anna', messageType: 'audio');
  const tchat = TchatModel(participants: ['me', 'anna']);

  late _FakeUsers users;
  var delegated = 0;
  Widget delegate(BuildContext c, WidgetRef r, MessageModel m, TchatModel t) {
    delegated++;
    // Comme CustomVoiceTrack : l'expéditeur DOIT être chargé, sinon `sender!` lève.
    expect(r.read(tchatUserListProvider).getById(m.senderId), isNotNull);
    return const Text('vocal');
  }

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(ProviderScope(
        overrides: [tchatUserListProvider.overrideWith((_) => users)],
        child: MaterialApp(home: Scaffold(body: SenderReadyAudio(message: message, tchat: tchat, delegate: delegate))),
      ));

  setUp(() {
    users = _FakeUsers();
    delegated = 0;
  });

  testWidgets('expéditeur absent : espace réservé borné, rien n\'est délégué, le chargement est demandé une fois', (tester) async {
    users.failWith = StateError('lent'); // le chargement n'aboutit pas : l'espace réservé reste
    await pump(tester);
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(delegated, 0);
    expect(find.byKey(SenderReadyAudio.placeholderKey), findsOneWidget);
    final size = tester.getSize(find.byKey(SenderReadyAudio.placeholderKey));
    expect(size.width, inInclusiveRange(1, 800));
    expect(size.height, inInclusiveRange(1, 100));
    expect(users.adds, ['anna']);
  });

  testWidgets('dès que l\'expéditeur arrive : délégation au constructeur du paquet', (tester) async {
    await pump(tester);
    await tester.pump();
    await tester.pump();

    expect(users.adds, ['anna']);
    expect(find.text('vocal'), findsOneWidget);
    expect(find.byKey(SenderReadyAudio.placeholderKey), findsNothing);
  });

  testWidgets('expéditeur déjà chargé : délégation directe, aucun chargement demandé', (tester) async {
    users.userList = [const SocialUser(id: 'anna')];
    await pump(tester);

    expect(find.text('vocal'), findsOneWidget);
    expect(users.adds, isEmpty);
  });

  testWidgets('reconstructions : le chargement n\'est demandé qu\'une fois', (tester) async {
    users.failWith = StateError('lent');
    await pump(tester);
    await tester.pump();
    users.notifyListeners();
    await tester.pump();
    await tester.pump();

    expect(users.adds, hasLength(1));
  });

  testWidgets('expéditeur entré dans la liste SANS notification : la bulle s\'affiche à la relecture', (tester) async {
    users.failWith = StateError('lent'); // addUserToList n'aboutit pas…
    await pump(tester);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(SenderReadyAudio.placeholderKey), findsOneWidget);

    // … mais l'écran de conversation du paquet charge l'expéditeur de son côté, sans prévenir les écouteurs.
    users.userList = [const SocialUser(id: 'anna')];
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(find.text('vocal'), findsOneWidget);
  });

  testWidgets('la relecture s\'arrête au bout de dix secondes', (tester) async {
    users.failWith = StateError('lent');
    await pump(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 11));

    users.userList = [const SocialUser(id: 'anna')];
    await tester.pump(const Duration(seconds: 2));

    expect(find.byKey(SenderReadyAudio.placeholderKey), findsOneWidget);
    expect(delegated, 0);
  });

  test('la carte des constructeurs garde text, media, event, gif et remplace audio', () {
    final b = chatMessageContentBuilders();
    expect(b.keys.toSet(), {'text', 'audio', 'media', 'event', 'gif'});
    const defaults = TchatMessageConfig();
    for (final k in ['text', 'media', 'event', 'gif']) {
      expect(identical(b[k], defaults.messageContentBuilders[k]), isTrue, reason: k);
    }
    expect(identical(b['audio'], defaults.messageContentBuilders['audio']), isFalse);
  });
}
