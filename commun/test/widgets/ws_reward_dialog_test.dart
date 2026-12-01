import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Widget _host(Future<void> Function(BuildContext) open) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: Builder(builder: (context) => TextButton(onPressed: () => open(context), child: const Text('open')))),
      ),
    );

Future<void> _show(BuildContext context, {int points = 50}) => showWsRewardDialog(
      context,
      titleLead: 'Félicitations, vous avez pris ',
      titleAccent: 'une photo dans 10 établissements',
      titleTail: ' !',
      intro: 'Vous remportez',
      points: points,
      pointsLabel: 'points VIP',
      balanceLabel: 'Votre solde',
      balanceValue: '320 pts → 370 pts',
      confirmLabel: 'Super !',
    );

void main() {
  testWidgets('affiche le gain, le titre en deux couleurs, le solde et le bouton', (tester) async {
    await tester.pumpWidget(_host(_show));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('+50'), findsOneWidget);
    expect(find.text('points VIP'), findsOneWidget);
    expect(find.text('Vous remportez'), findsOneWidget);
    expect(find.text('Votre solde'), findsOneWidget);
    expect(find.text('320 pts → 370 pts'), findsOneWidget);
    expect(find.text('Super !'), findsOneWidget);

    // Titre = un seul texte riche : début et fin en navy, le milieu en vert.
    final title = tester.widget<RichText>(find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().startsWith('Félicitations')));
    expect(title.text.toPlainText(), 'Félicitations, vous avez pris une photo dans 10 établissements !');
    // Text.rich enveloppe notre TextSpan racine (style navy) dans un TextSpan de thème.
    final root = (title.text as TextSpan).children!.single as TextSpan;
    final spans = root.children!.cast<TextSpan>();
    expect(root.style!.color, WsColor.navy);
    expect(spans[0].text, 'Félicitations, vous avez pris ');
    expect(spans[0].style, isNull); // hérite du navy
    expect(spans[1].text, 'une photo dans 10 établissements');
    expect(spans[1].style!.color, WsColor.primaryFeed);
    expect(spans[2].text, ' !');
  });

  testWidgets('le montant suit les points reçus', (tester) async {
    await tester.pumpWidget(_host((c) => _show(c, points: 100)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('+100'), findsOneWidget);
    expect(find.text('+50'), findsNothing);
  });

  testWidgets('« Super ! » ferme la modale', (tester) async {
    await tester.pumpWidget(_host(_show));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Super !'));
    await tester.pumpAndSettle();
    expect(find.text('Super !'), findsNothing);
  });

  testWidgets('toucher le voile ferme aussi la modale (récompense : rien à refuser)', (tester) async {
    await tester.pumpWidget(_host(_show));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Super !'), findsNothing);
  });
}
