import 'dart:convert';
import 'dart:io';

// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/model/conversation.dart';

MessageModel _msg(String type, [String? content]) => MessageModel(tchatId: 'a_b', senderId: 'b', messageType: type, content: content);

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  test('Conversation.from : correspondant et non-lu vus du compte', () {
    final sentAt = DateTime(2026, 9, 24, 14, 32);
    final t = TchatModel(id: 'a_b', participants: const ['a', 'b'], lastMessageSeenBy: const ['b'], lastMessage: _msg('text', 'Bonjour'), lastMessageSentAt: sentAt);

    final c = Conversation.from(t, 'a');
    expect(c.id, 'a_b');
    expect(c.otherUid, 'b');
    expect(c.unread, isTrue);
    expect(c.sentAt, sentAt);
    expect(Conversation.from(t.copyWith(lastMessageSeenBy: const ['a', 'b']), 'a').unread, isFalse);
  });

  test('lastMessagePreview : texte, photo, GIF, vocal, rien', () {
    expect(lastMessagePreview(_msg('text', '  On se retrouve au Barav ?  ')), 'On se retrouve au Barav ?');
    expect(lastMessagePreview(_msg('media')), 'Photo');
    expect(lastMessagePreview(_msg('media', 'La terrasse')), 'La terrasse');
    expect(lastMessagePreview(_msg('gif')), 'Photo');
    expect(lastMessagePreview(_msg('audio')), 'Message vocal');
    expect(lastMessagePreview(null), '');
  });

  test('visibleConversations : sans les conversations avec un bloqué', () {
    const list = [Conversation(id: 'a_b', otherUid: 'b'), Conversation(id: 'a_c', otherUid: 'c')];
    expect(visibleConversations(list, const {'c'}).map((c) => c.id), ['a_b']);
    expect(visibleConversations(list, const {}).length, 2);
  });

  group('conversationTchats (liste construite depuis allTchat, pas depuis le filtre du package)', () {
    final t0 = DateTime(2026, 9, 24, 10);
    TchatModel tchat(String id, {DateTime? at, bool message = true, bool isGroup = false, bool closed = false, List<TchatDeletedStatus>? deletedBy}) => TchatModel(
          id: id,
          participants: const ['me', 'b'],
          lastMessage: message ? _msg('text', 'Salut') : null,
          lastMessageSentAt: at ?? t0,
          isGroup: isGroup,
          closed: closed,
          deletedBy: deletedBy,
        );
    List<String?> ids(Iterable<TchatModel> list) => [for (final t in list) t.id];

    test('conversation neuve présente seulement dans allTchat : listée (défaut de recette, étapes 3 et 10)', () {
      expect(ids(conversationTchats(cached: const [], all: {'n': tchat('n')}, me: 'me')), ['n']);
    });

    test('sans message, groupe ou close : absente', () {
      final all = {'vide': tchat('vide', message: false), 'groupe': tchat('groupe', isGroup: true), 'close': tchat('close', closed: true)};
      expect(conversationTchats(cached: const [], all: all, me: 'me'), isEmpty);
    });

    test("effacée par moi : absente, sauf si un message est arrivé depuis", () {
      final all = {
        'effacee': tchat('effacee', at: t0, deletedBy: [TchatDeletedStatus(userId: 'me', deletedAt: t0.add(const Duration(minutes: 1)))]),
        'relancee': tchat('relancee', at: t0.add(const Duration(hours: 1)), deletedBy: [TchatDeletedStatus(userId: 'me', deletedAt: t0)]),
        'par-autre': tchat('par-autre', at: t0, deletedBy: [TchatDeletedStatus(userId: 'b', deletedAt: t0.add(const Duration(days: 1)))]),
      };
      expect(ids(conversationTchats(cached: const [], all: all, me: 'me'))..sort(), ['par-autre', 'relancee']);
    });

    test('plus récentes en tête, horodatage serveur en attente en premier', () {
      final all = {
        'ancienne': tchat('ancienne', at: t0),
        'recente': tchat('recente', at: t0.add(const Duration(hours: 2))),
        'en-cours': tchat('en-cours').copyWith(lastMessageSentAt: null),
      };
      expect(ids(conversationTchats(cached: const [], all: all, me: 'me')), ['en-cours', 'recente', 'ancienne']);
    });

    test('avant le premier instantané, le cache du package reste affiché ; allTchat prime ensuite', () {
      final cached = [tchat('c', at: t0)];
      expect(ids(conversationTchats(cached: cached, all: const {}, me: 'me')), ['c']);
      final updated = conversationTchats(cached: cached, all: {'c': tchat('c', at: t0.add(const Duration(hours: 1)))}, me: 'me');
      expect(updated.single.lastMessageSentAt, t0.add(const Duration(hours: 1)));
    });
  });
}
