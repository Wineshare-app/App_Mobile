import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/notification_provider.dart';
import 'package:wineshare/view/widget/notification_bell.dart';

Future<void> _pump(WidgetTester tester, int unread) => tester.pumpWidget(ProviderScope(
      overrides: [unreadCountProvider.overrideWithValue(unread)],
      child: const MaterialApp(home: Scaffold(body: Center(child: NotificationBell()))),
    ));

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  testWidgets('aucune non lue : la cloche seule, sans pastille', (tester) async {
    await _pump(tester, 0);

    expect(find.byIcon(WsGlyphs.notification), findsOneWidget);
    expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);
  });

  testWidgets('pastille avec le nombre de non lues du fournisseur', (tester) async {
    await _pump(tester, 3);

    expect(find.descendant(of: find.byKey(WsNotificationBell.badgeKey), matching: find.text('3')), findsOneWidget);
  });

  testWidgets('au-delà de 9 : « 9+ » (clé de traduction)', (tester) async {
    await _pump(tester, 10);

    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('la pastille suit le flux : elle apparaît puis disparaît avec les non lues', (tester) async {
    final count = StateProvider<int>((_) => 0);
    await tester.pumpWidget(ProviderScope(
      overrides: [unreadCountProvider.overrideWith((ref) => ref.watch(count))],
      child: const MaterialApp(home: Scaffold(body: Center(child: NotificationBell()))),
    ));
    expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);

    final container = ProviderScope.containerOf(tester.element(find.byType(NotificationBell)));
    container.read(count.notifier).state = 2;
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    container.read(count.notifier).state = 0;
    await tester.pump();
    expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);
  });
}
