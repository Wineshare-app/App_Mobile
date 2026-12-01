import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _doc({String type = 'like', DateTime? sendAt, bool isRead = false, Map<String, dynamic> extra = const {}}) => {
      'type': type,
      'title': 'Arnaud Doe',
      'body': 'a aimé votre publication.',
      'avatarUrl': null,
      'route': '/post/p1',
      'actorId': 'arnaud',
      'sendAt': Timestamp.fromDate(sendAt ?? DateTime(2026, 10, 19, 10)),
      'isRead': isRead,
      ...extra,
    };

void main() {
  late FakeFirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> col() => db.collection('users').doc('anna').collection('notifications');

  setUp(() => db = FakeFirebaseFirestore());

  test('lit tous les champs du contrat', () async {
    await col().doc('comment-c1').set(_doc(type: 'comment', extra: {'excerpt': 'Très bon vin', 'avatarUrl': 'https://x/a.jpg'}));
    final n = AppNotification.fromDoc(await col().doc('comment-c1').get());

    expect(n.id, 'comment-c1');
    expect(n.type, 'comment');
    expect(n.title, 'Arnaud Doe');
    expect(n.body, 'a aimé votre publication.');
    expect(n.avatarUrl, 'https://x/a.jpg');
    expect(n.excerpt, 'Très bon vin');
    expect(n.route, '/post/p1');
    expect(n.actorId, 'arnaud');
    expect(n.sendAt, DateTime(2026, 10, 19, 10));
    expect(n.isRead, isFalse);
  });

  test('sendAt absent (écriture serveur en attente) : accepté', () async {
    await col().doc('n1').set(_doc()..remove('sendAt'));
    expect(AppNotification.fromDoc(await col().doc('n1').get()).sendAt, isNull);
  });

  test('document au format du skeleton (sender, metadata) : ne plante pas, sans route', () async {
    await col().doc('n1').set({
      'title': 'Titre',
      'body': 'Corps',
      'sender': {'id': 'x', 'firstname': 'Marc'},
      'metadata': {'a': 1},
      'sendAt': Timestamp.fromDate(DateTime(2026, 10, 19)),
    });
    final n = AppNotification.fromDoc(await col().doc('n1').get());

    expect(n.title, 'Titre');
    expect(n.route, isNull);
    expect(n.actorId, isNull);
    expect(n.isRead, isTrue); // champ absent : ne gonfle pas la pastille
  });

  test('champs mal typés : valeurs par défaut, sans exception', () async {
    await col().doc('n1').set({'type': 3, 'title': 7, 'body': null, 'route': 5, 'sendAt': 'hier', 'isRead': 'non', 'excerpt': 1, 'avatarUrl': 2});
    final n = AppNotification.fromDoc(await col().doc('n1').get());

    expect((n.type, n.title, n.body), ('', '', ''));
    expect((n.route, n.sendAt, n.excerpt, n.avatarUrl), (null, null, null, null));
  });

  test('demande d\'ami : seul friend_request affiche Accepter / Refuser', () {
    expect(const AppNotification(id: 'n', type: 'friend_request').isFriendRequest, isTrue);
    expect(const AppNotification(id: 'n', type: 'friend_accepted').isFriendRequest, isFalse);
  });
}
