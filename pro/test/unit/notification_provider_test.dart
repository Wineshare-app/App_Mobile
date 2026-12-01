import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/notification_provider.dart';

const _uid = 'pro1';

Map<String, dynamic> _doc({bool isRead = false, DateTime? sendAt}) => {
      'type': 'post',
      'title': 'Arnaud Doe',
      'body': 'a publié une dégustation chez vous.',
      'route': '/establishment/le-barav',
      'sendAt': Timestamp.fromDate(sendAt ?? DateTime(2026, 10, 20, 10)),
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

  ProviderContainer container({String? uid = _uid}) {
    final c = ProviderContainer(overrides: [
      myUidProvider.overrideWithValue(uid),
      notificationRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(c.dispose);
    // autoDispose : garde le flux en vie le temps du test.
    c.listen(notificationsProvider, (_, _) {});
    return c;
  }

  group('notificationsProvider', () {
    test('mes notifications, la plus récente d\'abord', () async {
      await col().doc('old').set(_doc(sendAt: DateTime(2026, 10, 18)));
      await col().doc('new').set(_doc(sendAt: DateTime(2026, 10, 20)));
      await col().doc('mid').set(_doc(sendAt: DateTime(2026, 10, 19)));
      await col('autre').doc('x').set(_doc());

      final list = await container().read(notificationsProvider.future);

      expect(list.map((n) => n.id), ['new', 'mid', 'old']);
    });

    test('uid absent (déconnecté) : liste vide, sans lecture', () async {
      await col().doc('a').set(_doc());

      expect(await container(uid: null).read(notificationsProvider.future), isEmpty);
    });
  });

  group('unreadCountProvider', () {
    test('compte les non lues', () async {
      await col().doc('a').set(_doc());
      await col().doc('b').set(_doc());
      await col().doc('c').set(_doc(isRead: true));
      final c = container();

      await c.read(notificationsProvider.future);

      expect(c.read(unreadCountProvider), 2);
    });

    test('uid absent : 0 non lue', () async {
      await col().doc('a').set(_doc());
      final c = container(uid: null);

      await c.read(notificationsProvider.future);

      expect(c.read(unreadCountProvider), 0);
    });

    test('avant le premier chargement : 0', () {
      expect(container().read(unreadCountProvider), 0);
    });
  });
}
