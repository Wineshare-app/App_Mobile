import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';

Timestamp _daysAgo(int d) => Timestamp.fromDate(DateTime.now().subtract(Duration(days: d)));

Future<void> _pair(FakeFirebaseFirestore db, String from, String to, {bool accepted = false, int sentDaysAgo = 1, int? acceptedDaysAgo}) =>
    db.collection(kFriendships).doc(friendshipId(from, to)).set({
      'participants': [from, to]..sort(),
      'from': from,
      'to': to,
      'status': accepted ? 'accepted' : 'pending',
      'sentAt': _daysAgo(sentDaysAgo),
      if (acceptedDaysAgo != null) 'acceptedAt': _daysAgo(acceptedDaysAgo),
    });

/// Moi = `me`. Amis : `old` (il y a 10 j), `recent` (il y a 1 j), `blocked` (bloqué). Envoyées : `s1` (3 j), `s2` (1 j).
/// Reçue : `r1`. Amitié entre tiers : `recent` ↔ `x`.
Future<ProviderContainer> _container({String? me = 'me'}) async {
  final db = FakeFirebaseFirestore();
  await _pair(db, 'me', 'old', accepted: true, acceptedDaysAgo: 10);
  await _pair(db, 'recent', 'me', accepted: true, acceptedDaysAgo: 1);
  await _pair(db, 'me', 'blocked', accepted: true, acceptedDaysAgo: 2);
  await _pair(db, 'me', 's1', sentDaysAgo: 3);
  await _pair(db, 'me', 's2', sentDaysAgo: 1);
  await _pair(db, 'r1', 'me');
  await _pair(db, 'recent', 'x', accepted: true, acceptedDaysAgo: 5);
  await _pair(db, 'old', 'x', accepted: true, acceptedDaysAgo: 5);
  final container = ProviderContainer(overrides: [
    myUidProvider.overrideWithValue(me),
    blockedIdsProvider.overrideWithValue(const {'blocked'}),
    friendRepositoryProvider.overrideWithValue(FriendRepository(db)),
  ]);
  addTearDown(container.dispose);
  container.listen(friendshipsProvider, (_, _) {});
  await container.read(friendshipsProvider.future);
  return container;
}

List<String> _others(List<Friendship> list) => [for (final f in list) f.other('me')];

void main() {
  test('amis : acceptés seulement, plus récents en tête, bloqués exclus', () async {
    final c = await _container();
    expect(_others(c.read(friendsProvider).requireValue), ['recent', 'old']);
  });

  test('envoyées et reçues : plus anciennes en tête', () async {
    final c = await _container();
    expect(_others(c.read(sentProvider).requireValue), ['s1', 's2']);
    expect(_others(c.read(receivedProvider).requireValue), ['r1']);
  });

  test('statut vis-à-vis de chaque personne', () async {
    final c = await _container();
    expect(c.read(friendStatusProvider('old')), FriendStatus.friends);
    expect(c.read(friendStatusProvider('s1')), FriendStatus.sent);
    expect(c.read(friendStatusProvider('r1')), FriendStatus.received);
    expect(c.read(friendStatusProvider('x')), FriendStatus.none);
  });

  test('amis en commun : intersection avec mes amis', () async {
    final c = await _container();
    expect(await c.read(mutualFriendsProvider('x').future), 2);
    expect(await c.read(mutualFriendsProvider('s1').future), 0);
  });

  test('déconnecté : aucune relation', () async {
    final c = await _container(me: null);
    expect(c.read(friendsProvider).requireValue, isEmpty);
    expect(c.read(friendStatusProvider('old')), FriendStatus.none);
  });
}
