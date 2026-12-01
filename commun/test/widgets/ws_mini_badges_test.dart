import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: child)));

void main() {
  testWidgets('aucun badge → rien', (t) async {
    await t.pumpWidget(host(const WsMiniBadges(badgeXp: {})));
    expect(find.byType(Icon), findsNothing);
  });
  testWidgets('3 badges, ordre Fidèles · Explorateur · Sommelier, couleur du niveau', (t) async {
    await t.pumpWidget(host(const WsMiniBadges(badgeXp: {'sommelier': 443, 'explorateur': 380, 'fideles': 94})));
    final icons = t.widgetList<Icon>(find.byType(Icon)).map((i) => i.icon).toList();
    expect(icons, [WsGlyphs.profile2userFilled, WsGlyphs.magicStarFilled, WsGlyphs.glassFilled]);
    final dots = t.widgetList<Container>(find.byKey(const ValueKey('mini-badge-dot'))).toList();
    expect((dots.first.decoration as BoxDecoration).color, WsColor.badgeGreen);
    expect((dots.last.decoration as BoxDecoration).color, WsColor.badgeGold);
  });
}
