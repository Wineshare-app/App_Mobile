import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/meta_events.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter.oddbit.id/facebook_app_events');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  String name(MethodCall c) => (c.arguments as Map)['name'] as String;

  test('création de compte : fb_mobile_complete_registration avec la méthode', () async {
    await MetaEvents.registrationCompleted('google.com');
    expect(name(calls.single), 'fb_mobile_complete_registration');
    expect((calls.single.arguments as Map)['parameters'], {'fb_registration_method': 'google.com'});
  });

  test('première publication et suivi : noms attendus par la campagne', () async {
    await MetaEvents.firstPost();
    await MetaEvents.follow();
    expect(calls.map(name), ['wineshare_first_post', 'wineshare_follow']);
  });

  test('SDK absent ou non initialisé : aucune erreur remontée', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: 'sdk_not_initialized'));
    await expectLater(MetaEvents.follow(), completes);
    messenger.setMockMethodCallHandler(channel, null);
    await expectLater(MetaEvents.follow(), completes);
  });

  group('isFirstPost', () {
    Future<bool> firstPost(Map<String, dynamic>? userData) async {
      final db = FakeFirebaseFirestore();
      if (userData != null) await db.collection(FsCollections.users).doc('u').set({'userData': userData});
      return MetaEvents.isFirstPost('u', db);
    }

    test('compte sans compteur ou sans fiche : oui', () async {
      expect(await firstPost(null), isTrue);
      expect(await firstPost({'postCount': 0}), isTrue);
    });
    test('déjà publié : non', () async => expect(await firstPost({'postCount': 2}), isFalse));
    test('tout supprimé mais un vin déjà dégusté : non', () async => expect(await firstPost({'postCount': 0, 'wineCount': 1}), isFalse));
  });
}
