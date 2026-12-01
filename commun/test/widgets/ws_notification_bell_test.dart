import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, int unread, {VoidCallback? onPressed}) => tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: WsNotificationBell(unread: unread, tooltip: 'Notifications', moreLabel: '9+', onPressed: onPressed ?? () {}))),
    ));

void main() {
  testWidgets('couleur : bleu marine par défaut (le client), celle de l\'app si elle en fournit une (le pro : icônes vertes)', (tester) async {
    await _pump(tester, 0);
    expect(tester.widget<Icon>(find.byIcon(WsGlyphs.notification)).color, WsColor.navy);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(child: WsNotificationBell(unread: 0, tooltip: 'Notifications', moreLabel: '9+', color: WsColor.primaryFeed, onPressed: () {})),
      ),
    ));
    expect(tester.widget<Icon>(find.byIcon(WsGlyphs.notification)).color, WsColor.primaryFeed);
  });

  testWidgets('aucune non lue : la cloche seule, sans pastille', (tester) async {
    await _pump(tester, 0);

    expect(find.byIcon(WsGlyphs.notification), findsOneWidget);
    expect(find.byKey(WsNotificationBell.badgeKey), findsNothing);
  });

  testWidgets('pastille rouge avec le nombre de non lues', (tester) async {
    await _pump(tester, 3);

    expect(find.byKey(WsNotificationBell.badgeKey), findsOneWidget);
    expect(find.descendant(of: find.byKey(WsNotificationBell.badgeKey), matching: find.text('3')), findsOneWidget);
    final badge = tester.widget<Container>(find.byKey(WsNotificationBell.badgeKey));
    expect((badge.decoration! as BoxDecoration).color, WsColor.danger);
  });

  testWidgets('jusqu\'à 9 : le nombre exact ; au-delà : le libellé « 9+ » fourni', (tester) async {
    await _pump(tester, 9);
    expect(find.text('9'), findsOneWidget);

    await _pump(tester, 10);
    expect(find.text('9+'), findsOneWidget);
    expect(find.text('10'), findsNothing);

    await _pump(tester, 250);
    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('tap : onPressed ; le tooltip est celui fourni', (tester) async {
    var taps = 0;
    await _pump(tester, 1, onPressed: () => taps++);

    await tester.tap(find.byType(IconButton));

    expect(taps, 1);
    expect(tester.widget<IconButton>(find.byType(IconButton)).tooltip, 'Notifications');
  });
}
