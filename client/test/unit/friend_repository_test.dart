import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/repository/friend_repository.dart';

Future<FakeFirebaseFirestore> _db() async {
  final db = FakeFirebaseFirestore();
  await db.collection('users').doc('a').set({'firstname': 'Anna', 'lastname': 'Clark', 'userType': 'client'});
  await db.collection('users').doc('b').set({'firstname': 'Marc', 'lastname': 'Dubois', 'pseudo': 'marc_d', 'pseudoLower': 'marc_d', 'userType': 'client'});
  return db;
}

Future<Map<String, dynamic>?> _pair(FakeFirebaseFirestore db, String id) async => (await db.collection(kFriendships).doc(id).get()).data();
Future<int?> _count(FakeFirebaseFirestore db, String uid) async => (await db.collection('users').doc(uid).get()).data()?['userData']?['friendCount'] as int?;

void main() {
  group('invite', () {
    test('crée une invitation en attente, une seule fois', () async {
      final db = await _db();
      final repo = FriendRepository(db);

      expect(await repo.invite('a', 'b'), FriendStatus.sent);
      final sentAt = (await _pair(db, 'a_b'))?['sentAt'];
      // Rien d'écrit la seconde fois : `none`, pour que l'appelant n'envoie pas un second push.
      expect(await repo.invite('a', 'b'), FriendStatus.none);
      expect((await _pair(db, 'a_b'))?['sentAt'], sentAt);

      final data = await _pair(db, 'a_b');
      expect(data?['participants'], ['a', 'b']);
      expect(data?['from'], 'a');
      expect(data?['to'], 'b');
      expect(data?['status'], 'pending');
      expect(data?['sentAt'], isA<Timestamp>());
      expect(await _count(db, 'a'), isNull);
    });

    test("inviter quelqu'un qui m'a invité = accepter", () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('a', 'b');

      expect(await repo.invite('b', 'a'), FriendStatus.friends);

      expect((await _pair(db, 'a_b'))?['status'], 'accepted');
      expect(await _count(db, 'a'), 1);
      expect(await _count(db, 'b'), 1);
      // Déjà amis : rien d'écrit.
      expect(await repo.invite('a', 'b'), FriendStatus.none);
      expect(await _count(db, 'a'), 1);
    });

    test('soi-même : rien', () async {
      final db = await _db();
      expect(await FriendRepository(db).invite('a', 'a'), FriendStatus.none);
      expect((await db.collection(kFriendships).get()).docs, isEmpty);
    });
  });

  group('accept', () {
    test('le destinataire accepte : +1 sur les deux comptes, une seule fois', () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('a', 'b');

      expect(await repo.accept('b', 'a'), isTrue);
      expect(await repo.accept('b', 'a'), isFalse);

      final data = await _pair(db, 'a_b');
      expect(data?['status'], 'accepted');
      expect(data?['acceptedAt'], isA<Timestamp>());
      expect(await _count(db, 'a'), 1);
      expect(await _count(db, 'b'), 1);
    });

    test("l'expéditeur ne peut pas accepter sa propre invitation", () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('a', 'b');

      expect(await repo.accept('a', 'b'), isFalse);
      expect((await _pair(db, 'a_b'))?['status'], 'pending');
    });

    test("invitation disparue : false", () async {
      final db = await _db();
      expect(await FriendRepository(db).accept('b', 'a'), isFalse);
    });

    test("compte de l'autre supprimé : aucun document users recréé", () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('ghost', 'a');

      expect(await repo.accept('a', 'ghost'), isTrue);

      expect(await _count(db, 'a'), 1);
      expect((await db.collection('users').doc('ghost').get()).exists, isFalse);
    });
  });

  group('resend', () {
    test("l'expéditeur remet sentAt à maintenant, pas le destinataire", () async {
      final db = await _db();
      final repo = FriendRepository(db);
      final old = Timestamp.fromDate(DateTime(2026, 1, 1));
      await db.collection(kFriendships).doc('a_b').set({'participants': ['a', 'b'], 'from': 'a', 'to': 'b', 'status': 'pending', 'sentAt': old});

      expect(await repo.resend('b', 'a'), isFalse);
      expect((await _pair(db, 'a_b'))?['sentAt'], old);

      expect(await repo.resend('a', 'b'), isTrue);
      expect(((await _pair(db, 'a_b'))?['sentAt'] as Timestamp).toDate().isAfter(old.toDate()), isTrue);
    });

    test('invitation acceptée entre-temps : false, sentAt intact', () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('a', 'b');
      await repo.accept('b', 'a');
      final sentAt = (await _pair(db, 'a_b'))?['sentAt'];

      expect(await repo.resend('a', 'b'), isFalse);
      expect((await _pair(db, 'a_b'))?['sentAt'], sentAt);
    });
  });

  group('decline', () {
    test('appelle la fonction serveur avec l\'expéditeur, sans toucher à Firestore (le serveur supprime la demande et notifie)', () async {
      final db = await _db();
      final calls = <String>[];
      final repo = FriendRepository(db, (uid) async => calls.add(uid));
      await repo.invite('a', 'b');

      await repo.decline('a');

      expect(calls, ['a']);
      expect(await _pair(db, 'a_b'), isNotNull);
    });

    test('l\'échec du serveur remonte à l\'appelant', () async {
      final repo = FriendRepository(await _db(), (_) => Future.error(StateError('réseau')));
      expect(repo.decline('a'), throwsStateError);
    });
  });

  group('unlink', () {
    test('amitié : supprimée, −1 sur les deux comptes', () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('a', 'b');
      await repo.accept('b', 'a');

      await repo.unlink('b', 'a');

      expect(await _pair(db, 'a_b'), isNull);
      expect(await _count(db, 'a'), 0);
      expect(await _count(db, 'b'), 0);
    });

    test('invitation : supprimée, compteurs intacts', () async {
      final db = await _db();
      final repo = FriendRepository(db);
      await repo.invite('a', 'b');

      await repo.unlink('b', 'a');

      expect(await _pair(db, 'a_b'), isNull);
      expect(await _count(db, 'a'), isNull);
      expect(await _count(db, 'b'), isNull);
    });

    test('aucune relation : sans effet', () async {
      final db = await _db();
      await FriendRepository(db).unlink('a', 'b');
      expect((await db.collection(kFriendships).get()).docs, isEmpty);
    });
  });

  test('watchMine émet mes relations', () async {
    final db = await _db();
    final repo = FriendRepository(db);
    await repo.invite('a', 'b');

    final mine = await repo.watchMine('a').first;

    expect(mine.single.statusFor('a'), FriendStatus.sent);
  });

  test('friendsOf : amis acceptés seulement', () async {
    final db = await _db();
    final repo = FriendRepository(db);
    await repo.invite('b', 'a');
    await repo.accept('a', 'b');
    await repo.invite('b', 'c');

    expect(await repo.friendsOf('b'), {'a'});
  });

  group('searchUsers', () {
    Future<FakeFirebaseFirestore> db() async {
      final db = await _db();
      await db.collection('users').doc('c').set({'firstname': 'Léa', 'lastname': 'Martin', 'pseudo': 'lea.m', 'pseudoLower': 'lea.m', 'userType': 'client'});
      await db.collection('users').doc('p').set({'firstname': 'Marcel', 'lastname': 'Pro', 'userType': 'pro'});
      await db.collection('users').doc('x').set({'firstname': 'Maria', 'lastname': 'Bloquée', 'userType': 'client'});
      return db;
    }

    test('prénom, nom et pseudo, sans doublon, sans moi, pro ni exclus', () async {
      final repo = FriendRepository(await db());

      final ids = (await repo.searchUsers('ma', me: 'a', exclude: {'x'})).map((p) => p.id).toList();

      // « Marc » (prénom et pseudo marc_d, une seule fois), « Martin » (nom) ; ni Marcel (pro) ni Maria (exclue).
      expect(ids..sort(), ['b', 'c']);
    });

    test('pas de résultat pour moi-même', () async {
      final repo = FriendRepository(await db());
      expect(await repo.searchUsers('Anna', me: 'a'), isEmpty);
    });

    test('pseudo à majuscules : trouvé par son préfixe en minuscules (pseudoLower)', () async {
      final d = await db();
      await d.collection('users').doc('k').set({'firstname': 'Zoé', 'lastname': 'Durand', 'pseudo': 'Kofi_W', 'pseudoLower': 'kofi_w', 'userType': 'client'});

      final out = await FriendRepository(d).searchUsers('@kof', me: 'a');

      expect(out.map((p) => p.id), ['k']);
      expect(out.single.pseudo, 'Kofi_W');
    });

    test('« Prénom Nom » et « @pseudo » : premier mot interrogé, le reste filtré localement', () async {
      final repo = FriendRepository(await db());

      expect((await repo.searchUsers('Marc Dub', me: 'a')).map((p) => p.id), ['b']);
      expect((await repo.searchUsers('marc dubois', me: 'a')).map((p) => p.id), ['b']);
      expect((await repo.searchUsers('@marc', me: 'a')).map((p) => p.id), ['b']);
      expect(await repo.searchUsers('Marc Zola', me: 'a'), isEmpty);
    });

    test('moins de 2 caractères : aucune requête', () async {
      final repo = FriendRepository(await db());
      expect(await repo.searchUsers(' m ', me: 'a'), isEmpty);
    });
  });

  group('profilesByIds (identifiants renvoyés par la recherche)', () {
    Future<FakeFirebaseFirestore> db() async {
      final db = await _db();
      await db.collection('users').doc('c').set({'firstname': 'Léa', 'lastname': 'Martin', 'pseudo': 'lea.m', 'pseudoLower': 'lea.m', 'userType': 'client'});
      await db.collection('users').doc('p').set({'firstname': 'Marcel', 'lastname': 'Pro', 'userType': 'pro'});
      await db.collection('users').doc('x').set({'firstname': 'Maria', 'lastname': 'Bloquée', 'userType': 'client'});
      return db;
    }

    test('garde l’ordre de pertinence reçu, avec la même forme de profil que la recherche par préfixe', () async {
      final repo = FriendRepository(await db());

      final out = await repo.profilesByIds(['c', 'b'], me: 'a');

      expect(out.map((p) => p.id), ['c', 'b']);
      expect(out.first.displayName, 'Léa Martin');
      expect(out.first.pseudo, 'lea.m');
      expect(out.last.displayName, 'Marc Dubois');
    });

    test('mêmes exclusions : moi, bloqués, comptes pro ; document absent ou doublon ignorés', () async {
      final repo = FriendRepository(await db());

      final out = await repo.profilesByIds(['a', 'x', 'p', 'fantome', 'b', 'b', 'c'], me: 'a', exclude: {'x'});

      expect(out.map((p) => p.id), ['b', 'c']);
    });

    test('aucun identifiant : aucun résultat', () async {
      expect(await FriendRepository(await db()).profilesByIds(const [], me: 'a'), isEmpty);
    });

    test('plus de 10 identifiants : lus par lots, ordre conservé, 20 profils au plus', () async {
      final db = FakeFirebaseFirestore();
      final ids = [for (var i = 0; i < 30; i++) 'u${i.toString().padLeft(2, '0')}'];
      for (final id in ids) {
        await db.collection('users').doc(id).set({'firstname': id, 'lastname': 'Test', 'userType': 'client'});
      }

      final out = await FriendRepository(db).profilesByIds(ids.reversed.toList(), me: 'a');

      expect(out.map((p) => p.id), ids.reversed.take(kUserSearchMax));
      expect(out, hasLength(20));
    });

    test('moi et les bloqués ne comptent pas dans les 20 : ils sont retirés avant la lecture', () async {
      final db = FakeFirebaseFirestore();
      final ids = [for (var i = 0; i < 25; i++) 'u${i.toString().padLeft(2, '0')}'];
      for (final id in ids) {
        await db.collection('users').doc(id).set({'firstname': id, 'lastname': 'Test', 'userType': 'client'});
      }

      final out = await FriendRepository(db).profilesByIds(ids, me: 'u00', exclude: {'u01'});

      expect(out.first.id, 'u02');
      expect(out, hasLength(20));
    });
  });
}
