import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const _uid = 'anna';

Map<String, dynamic> _doc({DateTime? sendAt, bool isRead = false}) => {
      'type': 'like',
      'title': 'Arnaud Doe',
      'body': 'a aimé votre publication.',
      'avatarUrl': null,
      'route': '/post/p1',
      'actorId': 'arnaud',
      'sendAt': Timestamp.fromDate(sendAt ?? DateTime(2026, 10, 19, 10)),
      'isRead': isRead,
    };

void main() {
  late FakeFirebaseFirestore db;
  late NotificationRepository repo;

  CollectionReference<Map<String, dynamic>> col([String uid = _uid]) => db.collection('users').doc(uid).collection('notifications');

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = NotificationRepository(db);
  });

  test('watch : les 50 plus récentes de CET utilisateur, la plus récente en tête', () async {
    for (var i = 0; i < 55; i++) {
      await col().doc('n$i').set(_doc(sendAt: DateTime(2026, 10, 19).add(Duration(minutes: i))));
    }
    await col('autre').doc('x').set(_doc());

    final list = await repo.watch(_uid).first;

    expect(list, hasLength(50));
    expect(list.first.id, 'n54');
    expect(list.last.id, 'n5');
  });

  test('markRead : seuls les ids donnés passent à lu, rien d\'autre ne change', () async {
    await col().doc('a').set(_doc());
    await col().doc('b').set(_doc());
    await col().doc('c').set(_doc(isRead: true));

    await repo.markRead(_uid, ['a']);

    expect((await col().doc('a').get()).data(), {..._doc(), 'isRead': true});
    expect((await col().doc('b').get()).get('isRead'), isFalse);
    expect((await col().doc('c').get()).get('isRead'), isTrue);
  });

  test('markRead : liste vide, aucune écriture', () async {
    await repo.markRead(_uid, const []);
    expect((await col().get()).docs, isEmpty);
  });

  test('delete : supprime le document', () async {
    await col().doc('a').set(_doc());
    await col().doc('b').set(_doc());

    await repo.delete(_uid, 'a');

    expect((await col().get()).docs.map((d) => d.id), ['b']);
  });
}
