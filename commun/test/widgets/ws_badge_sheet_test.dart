import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const levelLabels = [
  WsLevelLabels(name: 'Débutant', condition: 'Goûter 1 vin', mention: 'Mention débutant'),
  WsLevelLabels(name: 'Confirmé', condition: 'Goûter 5 vins', mention: 'Mention confirmé'),
  WsLevelLabels(name: 'Expert', condition: 'Goûter 10 vins', mention: 'Mention expert'),
  WsLevelLabels(name: 'Maître', condition: 'Goûter 20 vins', mention: 'Mention maître'),
  WsLevelLabels(name: 'Légende', condition: 'Goûter 50 vins', mention: 'Mention légende'),
];

const labels443 = WsBadgeSheetLabels(
  name: 'Sommelier', description: 'desc', levelIndex: 'Niveau 3/5', progressTo: 'Progression vers Maître',
  xp: '43/200 XP', remaining: 'Encore 157 points…', allLevels: 'Tous les niveaux', levels: levelLabels,
);
const labelsMax = WsBadgeSheetLabels(
  name: 'Sommelier', description: 'desc', levelIndex: 'Niveau 5/5', progressTo: 'Progression vers Maître',
  xp: '200/200 XP', remaining: '', allLevels: 'Tous les niveaux', levels: levelLabels,
);

Widget host(void Function(BuildContext) onOpen) => ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(onPressed: () => onOpen(context), child: const Text('open')),
    ))));

void main() {
  testWidgets('443 xp : titre, niveau, description, progression, 5 niveaux, styles verrouillé/atteint', (tester) async {
    await tester.pumpWidget(host((context) => showWsBadgeSheet(context, badge: WsBadge.sommelier, progress: WsBadgeProgress.of(443), labels: labels443)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Sommelier'), findsOneWidget);
    expect(find.text('Niveau 3/5'), findsOneWidget);
    expect(find.text('Progression vers Maître'), findsOneWidget);
    expect(find.text('43/200 XP'), findsOneWidget);
    expect(find.text('Tous les niveaux'), findsOneWidget);
    expect(find.byType(WsLevelRow), findsNWidgets(5));
    final legende = tester.widget<Text>(find.text('Légende'));
    expect(legende.style, WsText.levelNameLocked);
    final expert = tester.widget<Text>(find.text('Expert'));
    expect(expert.style, WsText.levelName);
  });

  testWidgets('1000 xp : niveau max → pas de carte progression', (tester) async {
    await tester.pumpWidget(host((context) => showWsBadgeSheet(context, badge: WsBadge.sommelier, progress: WsBadgeProgress.of(1000), labels: labelsMax)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('progress-card')), findsNothing);
  });
}
