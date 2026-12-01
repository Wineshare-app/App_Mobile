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
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/messages_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/view/page/home/home_page.dart';

/// Routeur espion : retient les routes poussées (le reste de l'API n'est pas utilisé par le test).
class _SpyRouter implements StackRouter {
  final pushed = <PageRouteInfo>[];
  final pushedNamed = <String>[];
  @override
  StackRouter get root => this;
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route);
    return null;
  }

  @override
  Future<T?> pushNamed<T extends Object?>(String path, {Object? includePrefixMatches = false, OnNavigationFailure? onFailure}) async {
    pushedNamed.add(path);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_SpyRouter> _pump(WidgetTester tester, Widget page, {String? uid}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final previous = currentAuthUid;
  currentAuthUid = () => uid;
  addTearDown(() => currentAuthUid = previous);
  final spy = _SpyRouter();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)), // exige GetIt sinon
      myUidProvider.overrideWithValue(uid),
      blockedIdsProvider.overrideWithValue(const {}),
      conversationsProvider.overrideWithValue(const []),
      friendshipsProvider.overrideWith((ref) => Stream.value(const [])),
      feedControllerProvider.overrideWith((ref) => FeedController(PostRepository(FakeFirebaseFirestore()))),
    ],
    child: StackRouterScope(controller: spy, stateHash: 0, child: MaterialApp(home: Scaffold(body: page))),
  ));
  await tester.pump();
  return spy;
}

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  testWidgets('accueil : l\'avatar ouvre les Paramètres', (tester) async {
    final spy = await _pump(tester, const HomePage(), uid: 'anna');

    await tester.tap(find.byType(WsAvatar));
    await tester.pump();

    expect(spy.pushedNamed, ['app/profile']);
    expect(spy.pushed, isEmpty);
  });

  testWidgets('accueil, invité : l\'avatar affiche le mur de connexion et ne navigue pas', (tester) async {
    final spy = await _pump(tester, const HomePage());

    await tester.tap(find.byType(WsAvatar));
    await tester.pumpAndSettle();

    expect(find.text('Connectez-vous pour aller plus loin'), findsOneWidget);
    expect(spy.pushed, isEmpty);
    expect(spy.pushedNamed, isEmpty);
  });
}
