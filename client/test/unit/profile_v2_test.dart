import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';
import 'package:wineshare/util/post_actions.dart';

class _FailingFriends extends FriendRepository {
  _FailingFriends(super.db);
  @override
  Future<void> unlink(String me, String uid) => Future.error(StateError('réseau'));
}

void main() {
  group('ownedEstablishmentProvider (spec profil v2 §4.2)', () {
    late FakeFirebaseFirestore db;
    late ProviderContainer container;

    setUp(() async {
      db = FakeFirebaseFirestore();
      await db.collection(FsCollections.establishments).doc('le-barav').set({'name': 'Le Barav', 'ownerUid': 'pro'});
      container = ProviderContainer(overrides: [establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db))]);
    });
    tearDown(() => container.dispose());

    test('propriétaire → id de sa fiche', () async {
      expect(await container.read(ownedEstablishmentProvider('pro').future), 'le-barav');
    });

    test('particulier → null', () async {
      expect(await container.read(ownedEstablishmentProvider('anna').future), isNull);
    });
  });

  test('conditions des badges croissantes et alignées sur le barème serveur XP_PER_UNIT (spec profil v2 §2.2)', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    final conditions = fr['app']['user-profile']['badge']['condition'] as Map<String, dynamic>;
    // Seuil du niveau n = 200 × (n − 1) / XP par unité, Débutant = 1re unité (sommelier 20, explorateur et fideles 40 XP).
    const expected = {'sommelier': [1, 10, 20, 30, 40], 'explorateur': [1, 5, 10, 15, 20], 'fideles': [1, 5, 10, 15, 20]};
    for (final badge in WsBadge.values) {
      final byLevel = conditions[badge.id] as Map<String, dynamic>;
      final numbers = [for (final l in WsBadgeLevel.values) int.parse(RegExp(r'\d+').firstMatch(byLevel[l.name] as String)!.group(0)!)];
      expect(numbers, expected[badge.id], reason: badge.id);
    }
  });

  group('PostActions.applyBlock (spec profil v2 §4.4)', () {
    late FakeFirebaseFirestore db;

    setUp(() async {
      db = FakeFirebaseFirestore();
      for (final uid in ['me', 'x']) {
        await db.collection(FsCollections.users).doc(uid).set({'firstname': uid, 'userData': {'friendCount': 1}});
      }
      await db.collection(FsCollections.users).doc('me').collection(FsCollections.metadata).doc('metadata').set({'bloquedUsers': <String>[]});
      await FollowRepository(db).follow('me', 'x');
      await db.collection(kFriendships).doc(friendshipId('me', 'x')).set({'participants': ['me', 'x'], 'from': 'x', 'to': 'me', 'status': 'accepted'});
    });

    Future<List<dynamic>> blocked() async => (await db.collection(FsCollections.users).doc('me').collection(FsCollections.metadata).doc('metadata').get()).data()!['bloquedUsers'] as List<dynamic>;

    test('bloque, désabonne et retire l\'amitié', () async {
      await PostActions.applyBlock(me: 'me', uid: 'x', users: UserRepository(db), follows: FollowRepository(db), friends: FriendRepository(db));

      expect(await blocked(), ['x']);
      expect((await db.collection(FsCollections.users).doc('me').collection(FsCollections.following).doc('x').get()).exists, isFalse);
      expect((await db.collection(FsCollections.users).doc('x').collection(FsCollections.followers).doc('me').get()).exists, isFalse);
      expect((await db.collection(kFriendships).doc(friendshipId('me', 'x')).get()).exists, isFalse);
      for (final uid in ['me', 'x']) {
        expect((await db.collection(FsCollections.users).doc(uid).get()).data()!['userData']['friendCount'], 0, reason: uid);
      }
    });

    test('un lien non retiré n\'annule pas le blocage', () async {
      await PostActions.applyBlock(me: 'me', uid: 'x', users: UserRepository(db), follows: FollowRepository(db), friends: _FailingFriends(db));

      expect(await blocked(), ['x']);
      expect((await db.collection(FsCollections.users).doc('me').collection(FsCollections.following).doc('x').get()).exists, isFalse);
    });
  });
}
