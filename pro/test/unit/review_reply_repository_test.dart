import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/repository/review_reply_repository.dart';

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: 'pro1', logoUrl: 'https://x/logo.jpg');

void main() {
  late FakeFirebaseFirestore db;
  late ReviewReplyRepository repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = ReviewReplyRepository(db);
    await db.collection('posts').doc('p1').set({'replyCount': 0});
  });

  test('reply : commentaire signé de l\'établissement, texte nettoyé, replyCount + 1', () async {
    await repo.reply(postId: 'p1', establishment: _est, text: '  Merci !  ');

    final docs = (await db.collection('posts').doc('p1').collection('commentary').get()).docs;
    expect(docs, hasLength(1));
    final data = docs.single.data();
    expect(data['commentary'], 'Merci !');
    expect(data['sender']['id'], 'pro1');
    expect(data['sender']['firstname'], 'Le Barav');
    expect(data['sender']['lastname'], '');
    expect(data['sender']['userProfileImage']['url'], 'https://x/logo.jpg');
    expect((await db.collection('posts').doc('p1').get()).data()!['replyCount'], 1);
  });

  test('replyOf : seule la réponse du propriétaire compte', () async {
    final comments = db.collection('posts').doc('p1').collection('commentary');
    await comments.add({'sender': {'id': 'u2', 'firstname': 'Anna'}, 'commentary': 'Moi aussi', 'sendAt': Timestamp.now()});
    expect(await repo.replyOf('p1', ownerUid: 'pro1'), isNull);

    await comments.add({'sender': {'id': 'pro1', 'firstname': 'Le Barav'}, 'commentary': 'Merci Anna', 'sendAt': Timestamp.now()});
    expect((await repo.replyOf('p1', ownerUid: 'pro1'))?.commentary, 'Merci Anna');
  });
}
