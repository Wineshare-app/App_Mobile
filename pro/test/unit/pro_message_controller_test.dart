import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/controller/pro_message_controller.dart';

const _anna = SocialUser(id: 'anna', firstname: 'Anna');
final _tchat = TchatModel(participants: ['me', 'anna']);

void main() {
  test('correspondant connu : son uid', () {
    expect(profileUidToOpen(_tchat, 'me', (_) => _anna), 'anna');
  });

  test('connu par son pseudo seul : son uid', () {
    expect(profileUidToOpen(_tchat, 'me', (_) => const SocialUser(id: 'anna', firstname: '', pseudo: 'anna_w')), 'anna');
  });

  test('correspondant pas chargé : rien', () {
    expect(profileUidToOpen(_tchat, 'me', (_) => null), isNull);
  });

  test('supprimé (ni prénom ni pseudo) : rien', () {
    expect(profileUidToOpen(_tchat, 'me', (_) => const SocialUser(id: 'anna', firstname: '')), isNull);
  });

  test('groupe : rien', () {
    expect(profileUidToOpen(TchatModel(participants: ['me', 'anna'], isGroup: true), 'me', (_) => _anna), isNull);
  });

  test('moi inconnu : rien', () {
    expect(profileUidToOpen(_tchat, null, (_) => _anna), isNull);
  });

  test('seul participant = moi : rien', () {
    expect(profileUidToOpen(TchatModel(participants: ['me']), 'me', (_) => _anna), isNull);
  });
}
