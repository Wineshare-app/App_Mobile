import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';
import 'package:wineshare_pro/view/page/profile/user_profile_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

Future<void> _pump(WidgetTester tester, FakeFirebaseFirestore db, {bool withPost = false}) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await db.collection(FsCollections.users).doc('anna').set({'firstname': 'Anna', 'lastname': 'Clark', 'userData': <String, dynamic>{}});
  if (withPost) {
    await db.collection(FsCollections.posts).doc('p0').set({
      'authorId': 'anna',
      'status': 'published',
      'author': const PostAuthor(id: 'anna', firstname: 'Anna', lastname: 'Clark').toJson(),
      'establishment': const {'id': 'e1', 'name': 'Le Barav', 'city': 'Paris'},
      'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
    });
  }
  await tester.pumpWidget(ProviderScope(
    overrides: [
      peerProfileControllerProvider.overrideWith(
        (ref, uid) => ProfileController(users: UserRepository(db), posts: PostRepository(db), follows: FollowRepository(db), uid: uid),
      ),
    ],
    child: const MaterialApp(home: UserProfilePage(uid: 'anna')),
  ));
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(_loadFr);

  testWidgets('profil et une publication : nom, libellé, tuile, aucune action', (tester) async {
    await _pump(tester, FakeFirebaseFirestore(), withPost: true);

    expect(find.text('Anna Clark'), findsOneWidget);
    expect(find.text('Posts'), findsOneWidget);
    expect(find.byType(WsPostTile), findsOneWidget);
    expect(find.text('Suivre'), findsNothing);
    expect(find.text('Contacter'), findsNothing);
  });

  testWidgets('profil sans publication : état vide', (tester) async {
    await _pump(tester, FakeFirebaseFirestore());

    expect(find.text('Aucune publication'), findsOneWidget);
    expect(find.byType(WsPostTile), findsNothing);
  });

  testWidgets('document users absent : profil indisponible', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, db);
    await db.collection(FsCollections.users).doc('anna').delete();
    await tester.pump();
    await tester.pump();

    expect(find.text('Profil indisponible'), findsOneWidget);
  });
}
