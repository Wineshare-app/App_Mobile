import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart' show ButtonBack;
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:wineshare/view/page/profile/profile_tab_page.dart';
import 'package:wineshare/view/page/profile/user_profile_page.dart';

Future<void> _pump(WidgetTester tester, {String? me}) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = FakeFirebaseFirestore();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
      myUidProvider.overrideWithValue(me),
      userRepositoryProvider.overrideWithValue(UserRepository(db)),
      postRepositoryProvider.overrideWithValue(PostRepository(db)),
      followRepositoryProvider.overrideWithValue(FollowRepository(db)),
      establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
    ],
    child: const MaterialApp(home: ProfileTabPage()),
  ));
  await tester.pump();
}

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  testWidgets('invité : mur de connexion plein écran titré « Profil », sans profil ni flèche', (tester) async {
    await _pump(tester);

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Connectez-vous pour aller plus loin'), findsOneWidget);
    expect(find.byType(UserProfilePage), findsNothing);
    expect(find.byType(ButtonBack), findsNothing);
  });

  testWidgets('connecté : le profil de l\'utilisateur, en mode onglet', (tester) async {
    await _pump(tester, me: 'anna');

    final page = tester.widget<UserProfilePage>(find.byType(UserProfilePage));
    expect([page.uid, page.asTab], ['anna', true]);
    expect(find.text('Connectez-vous pour aller plus loin'), findsNothing);
  });
}
