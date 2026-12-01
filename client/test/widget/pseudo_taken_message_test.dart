import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/view/page/onboarding/profil_completion_page.dart';
import 'package:wineshare/view/page/settings/my_account_page.dart';

// Sans pseudonyme saisi ni refus antérieur, « Ce pseudonyme est déjà pris. » ne doit pas s'afficher.
Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json))],
    child: MaterialApp(home: page),
  ));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });

  final taken = 'app.profile.pseudo-taken'.tr();

  testWidgets('ProfilCompletionPage : pas de message « pseudo pris » sous le champ vide', (tester) async {
    await _pump(tester, const ProfilCompletionPage());
    expect(find.text(taken), findsNothing);
  });

  testWidgets('MyAccountPage : pas de message « pseudo pris » sous le champ vide', (tester) async {
    await _pump(tester, const MyAccountPage());
    expect(find.text(taken), findsNothing);
  });
}
