import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/controller/ws_message_controller.dart';

void main() {
  const anna = SocialUser(id: 'anna', firstname: 'Anna');
  final duo = TchatModel(participants: ['me', 'anna']);
  SocialUser? byId(String uid) => uid == 'anna' ? anna : null;

  test('correspondant connu : son uid', () => expect(profileUidToOpen(duo, 'me', byId), 'anna'));

  test('connu par pseudo seul : son uid', () {
    const pseudoOnly = SocialUser(id: 'anna', firstname: '', pseudo: 'anna_c');
    expect(profileUidToOpen(duo, 'me', (_) => pseudoOnly), 'anna');
  });

  test('correspondant introuvable : null', () => expect(profileUidToOpen(duo, 'me', (_) => null), isNull));

  test('prénom vide et pseudo nul (supprimé) : null', () {
    const deleted = SocialUser(id: 'anna', firstname: '');
    expect(profileUidToOpen(duo, 'me', (_) => deleted), isNull);
  });

  test('groupe : null', () {
    final group = TchatModel(participants: ['me', 'anna'], isGroup: true);
    expect(profileUidToOpen(group, 'me', byId), isNull);
  });

  test('moi inconnu : null', () => expect(profileUidToOpen(duo, null, byId), isNull));

  test('seul participant = moi : null', () {
    expect(profileUidToOpen(TchatModel(participants: ['me']), 'me', byId), isNull);
  });
}
