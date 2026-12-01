import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const labels443 = WsBadgeLabels(name: 'Sommelier', description: 'desc', levelOf: 'Niveau Expert', notStarted: 'Non commencé', xp: '43/200 XP', levelMax: 'Niveau max');
const labels0 = WsBadgeLabels(name: 'Sommelier', description: 'desc', levelOf: 'Niveau Expert', notStarted: 'Non commencé', xp: '0/200 XP', levelMax: 'Niveau max');
const labelsMax = WsBadgeLabels(name: 'Sommelier', description: 'desc', levelOf: 'Niveau Expert', notStarted: 'Non commencé', xp: '200/200 XP', levelMax: 'Niveau max');

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: child)));

void main() {
  testWidgets('443 xp : niveau, XP, pastille or, barre 0.215', (tester) async {
    await tester.pumpWidget(host(WsBadgeCard(badge: WsBadge.sommelier, progress: WsBadgeProgress.of(443), labels: labels443)));
    expect(find.text('Sommelier'), findsOneWidget);
    expect(find.text('Niveau Expert'), findsOneWidget);
    expect(find.text('43/200 XP'), findsOneWidget);
    final dot = tester.widget<Container>(find.byKey(const ValueKey('badge-dot')));
    expect((dot.decoration as BoxDecoration).color, WsColor.badgeGold);
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 0.215);
  });

  testWidgets('0 xp : non commencé, pastille idle, barre 0', (tester) async {
    await tester.pumpWidget(host(WsBadgeCard(badge: WsBadge.sommelier, progress: WsBadgeProgress.of(0), labels: labels0)));
    expect(find.text('Non commencé'), findsOneWidget);
    expect(find.text('0/200 XP'), findsOneWidget);
    final dot = tester.widget<Container>(find.byKey(const ValueKey('badge-dot')));
    expect((dot.decoration as BoxDecoration).color, WsColor.badgeIdle);
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 0);
  });

  testWidgets('1000 xp : niveau max, barre pleine', (tester) async {
    await tester.pumpWidget(host(WsBadgeCard(badge: WsBadge.sommelier, progress: WsBadgeProgress.of(1000), labels: labelsMax)));
    expect(find.text('Niveau max'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 1);
  });

  testWidgets('tap → callback', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsBadgeCard(badge: WsBadge.sommelier, progress: WsBadgeProgress.of(443), labels: labels443, onTap: () => called = true)));
    await tester.tap(find.byType(WsBadgeCard));
    expect(called, true);
  });
}
