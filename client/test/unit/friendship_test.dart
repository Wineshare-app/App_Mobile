import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/model/friendship.dart';

void main() {
  test('friendshipId : même id dans les deux sens, uids triés', () {
    expect(friendshipId('b', 'a'), 'a_b');
    expect(friendshipId('a', 'b'), 'a_b');
  });

  test('statusFor et other selon le point de vue', () {
    const pending = Friendship(id: 'a_b', from: 'a', to: 'b');
    expect(pending.statusFor('a'), FriendStatus.sent);
    expect(pending.statusFor('b'), FriendStatus.received);
    expect(pending.other('a'), 'b');
    expect(pending.other('b'), 'a');
    const friends = Friendship(id: 'a_b', from: 'a', to: 'b', accepted: true);
    expect(friends.statusFor('a'), FriendStatus.friends);
    expect(friends.statusFor('b'), FriendStatus.friends);
  });

  test('canResend : à partir de 24 h seulement', () {
    final now = DateTime(2026, 9, 24, 12);
    expect(canResend(null, now: now), isFalse);
    expect(canResend(now.subtract(const Duration(hours: 23, minutes: 59)), now: now), isFalse);
    expect(canResend(now.subtract(const Duration(hours: 24)), now: now), isTrue);
  });

  test('fromDoc : champs lus, sentAt absent toléré (écriture en attente)', () async {
    final db = FakeFirebaseFirestore();
    final ref = db.collection(kFriendships).doc('a_b');
    await ref.set({'participants': ['a', 'b'], 'from': 'a', 'to': 'b', 'status': 'accepted', 'acceptedAt': Timestamp.fromDate(DateTime(2026, 9, 1))});

    final f = Friendship.fromDoc(await ref.get());

    expect(f.id, 'a_b');
    expect(f.accepted, isTrue);
    expect(f.sentAt, isNull);
    expect(f.acceptedAt, DateTime(2026, 9, 1));
  });
}
