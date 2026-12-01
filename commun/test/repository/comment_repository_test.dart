import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late CommentRepository repo;
  const david = PostAuthor(id: 'u2', firstname: 'David', lastname: 'Lee');
  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = CommentRepository(db);
    await db.collection('posts').doc('p1').set({'replyCount': 0});
  });

  test('add : écrit le layout kosmos_commentary et incrémente replyCount', () async {
    await repo.add(postId: 'p1', draft: const CommentModel(sender: david, commentary: 'Top !', note: 4));
    final docs = (await db.collection('posts').doc('p1').collection('commentary').get()).docs;
    final data = docs.single.data();
    expect(data['commentary'], 'Top !');
    expect(data['note'], 4);
    expect(data['sender']['firstname'], 'David');
    expect((data['senderRef'] as DocumentReference).path, 'users/u2');
    expect(data['sendAt'], isNotNull);
    expect((await db.collection('posts').doc('p1').get()).data()!['replyCount'], 1);
  });

  test('add : une réponse porte metadata.replyTo et pas de note', () async {
    await repo.add(postId: 'p1', draft: CommentModel(sender: david, commentary: 'Merci', metadata: {'replyTo': const CommentReplyTo(commentId: 'c1', name: 'Anna Clark').toJson()}));
    final c = (await repo.watch('p1').first).single;
    expect(c.isReply, isTrue);
    expect(c.replyTo!.name, 'Anna Clark');
    expect(c.note, isNull);
  });

  test('watch : ordre chronologique', () async {
    await repo.add(postId: 'p1', draft: const CommentModel(sender: david, commentary: 'premier'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await repo.add(postId: 'p1', draft: const CommentModel(sender: david, commentary: 'second'));
    expect((await repo.watch('p1').first).map((c) => c.commentary), ['premier', 'second']);
  });

  test('un document malformé est ignoré, les valides sont retournés', () async {
    await repo.add(postId: 'p1', draft: const CommentModel(sender: david, commentary: 'valide'));
    await db.collection('posts').doc('p1').collection('commentary').doc('bad').set({'commentary': 'sans sender', 'sendAt': FieldValue.serverTimestamp()});
    final comments = await repo.watch('p1').first;
    expect(comments.map((c) => c.id), isNot(contains('bad')));
    expect(comments.single.commentary, 'valide');
  });

  group('update', () {
    Future<String> addAndGetId(CommentModel draft) async {
      await repo.add(postId: 'p1', draft: draft);
      return (await db.collection('posts').doc('p1').collection('commentary').get()).docs.single.id;
    }

    test('met à jour commentary, note et editedAt sans toucher au reste', () async {
      final id = await addAndGetId(const CommentModel(sender: david, commentary: 'Top !', note: 4));
      final before = (await db.collection('posts').doc('p1').collection('commentary').doc(id).get()).data()!;
      expect(before.containsKey('editedAt'), isFalse);
      await repo.update(postId: 'p1', commentId: id, text: 'Finalement bof', note: 2);
      final after = (await db.collection('posts').doc('p1').collection('commentary').doc(id).get()).data()!;
      expect(after['commentary'], 'Finalement bof');
      expect(after['note'], 2);
      expect(after['editedAt'], isNotNull);
      expect(after['sendAt'], before['sendAt']);
      expect(after['sender'], before['sender']);
      expect((after['senderRef'] as DocumentReference).path, 'users/u2');
    });

    test('note absente : le champ note n\'est pas écrit (réponse : reste sans note)', () async {
      final id = await addAndGetId(CommentModel(sender: david, commentary: 'Merci', metadata: {'replyTo': const CommentReplyTo(commentId: 'c1', name: 'Anna Clark').toJson()}));
      await repo.update(postId: 'p1', commentId: id, text: 'Merci beaucoup');
      final c = (await repo.watch('p1').first).single;
      expect(c.commentary, 'Merci beaucoup');
      expect(c.note, isNull);
      expect(c.replyTo!.commentId, 'c1'); // la réponse garde son replyTo
      final raw = (await db.collection('posts').doc('p1').collection('commentary').doc(id).get()).data()!;
      expect(raw['note'], isNull); // pas de note écrite par la modification
      expect(raw['editedAt'], isNotNull);
    });
  });

  test('delete : supprime le document seul, replyCount reste au serveur', () async {
    await repo.add(postId: 'p1', draft: const CommentModel(sender: david, commentary: 'à supprimer'));
    await repo.add(postId: 'p1', draft: const CommentModel(sender: david, commentary: 'à garder'));
    final target = (await repo.watch('p1').first).firstWhere((c) => c.commentary == 'à supprimer');
    await repo.delete(postId: 'p1', commentId: target.id);
    expect((await repo.watch('p1').first).map((c) => c.commentary), ['à garder']);
    expect((await db.collection('posts').doc('p1').get()).data()!['replyCount'], 2); // décrémenté par le déclencheur serveur, jamais par le client
  });
}
