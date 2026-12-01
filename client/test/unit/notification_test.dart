
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/notification_provider.dart';

const _uid = 'anna';

Map<String, dynamic> _doc({bool isRead = false}) => {
      'type': 'like',
      'title': 'Arnaud Doe',
      'body': 'a aimé votre publication.',
      'route': '/post/p1',
      'sendAt': Timestamp.fromDate(DateTime(2026, 10, 19, 10)),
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

  group('unreadCountProvider', () {
    ProviderContainer container({String? uid = _uid}) {
      final c = ProviderContainer(overrides: [
        myUidProvider.overrideWithValue(uid),
        notificationRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('compte les non lues', () async {
      await col().doc('a').set(_doc());
      await col().doc('b').set(_doc());
      await col().doc('c').set(_doc(isRead: true));
      final c = container();
      c.listen(notificationsProvider, (_, _) {}); // autoDispose : garde le flux en vie le temps du test

      await c.read(notificationsProvider.future);

      expect(c.read(unreadCountProvider), 2);
    });

    test('invité : liste vide, 0 non lue', () async {
      await col().doc('a').set(_doc());
      final c = container(uid: null);
      c.listen(notificationsProvider, (_, _) {});

      expect(await c.read(notificationsProvider.future), isEmpty);
      expect(c.read(unreadCountProvider), 0);
    });

    test('avant le premier chargement : 0', () {
      expect(container().read(unreadCountProvider), 0);
    });
  });
}
