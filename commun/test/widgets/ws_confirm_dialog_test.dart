import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

Widget _host(void Function(BuildContext) onPressed) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: Builder(builder: (context) => TextButton(onPressed: () => onPressed(context), child: const Text('open')))),
      ),
    );

void main() {
  testWidgets('confirm renvoie true, cancel renvoie false', (tester) async {
    bool? result;
    await tester.pumpWidget(_host((context) async {
      result = await showWsConfirmDialog(context, icon: WsGlyphs.trash, title: 'Supprimer ?', message: 'Irréversible.', confirmLabel: 'Supprimer', cancelLabel: 'Annuler', destructive: true);
    }));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer ?'), findsOneWidget);
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('fermer par la barrière renvoie false', (tester) async {
    bool? result;
    await tester.pumpWidget(_host((context) async {
      result = await showWsConfirmDialog(context, icon: WsGlyphs.calendar, title: 'Confirmer ?', message: 'Gratuit.', confirmLabel: 'Confirmer');
    }));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('showWsChoiceDialog : abandon par la barrière renvoie null (≠ false du bouton de gauche)', (tester) async {
    bool? result = false;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () async => result = await showWsChoiceDialog(context, icon: WsGlyphs.message, title: 'Contacter par', message: 'Choisissez.', confirmLabel: 'Téléphone', cancelLabel: 'Mail'),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10)); // voile
    await tester.pumpAndSettle();
    // Régression : avec `showWsConfirmDialog`, l'abandon renvoyait `false` — indistinguable de « Mail »,
    // ce qui ouvrait la messagerie alors que l'utilisateur avait fermé la modale.
    expect(result, isNull);
  });

  testWidgets('showWsChoiceDialog : l\'action supplémentaire s\'affiche sous la rangée, ferme la modale et se déclenche', (tester) async {
    bool? result = false;
    var extraTaps = 0;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () async => result = await showWsChoiceDialog(context, icon: WsGlyphs.message, title: 'Contacter par', message: 'Choisissez.', confirmLabel: 'Téléphone', cancelLabel: 'Mail', extraLabel: 'Message privé', onExtra: () => extraTaps++),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Message privé')).dy, greaterThan(tester.getBottomLeft(find.text('Téléphone')).dy));
    await tester.tap(find.text('Message privé'));
    await tester.pumpAndSettle();
    expect(extraTaps, 1);
    expect(result, isNull);
    expect(find.text('Contacter par'), findsNothing);
  });

  testWidgets('showWsChoiceDialog : sans extraLabel, aucun bouton supplémentaire', (tester) async {
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () => showWsChoiceDialog(context, icon: WsGlyphs.message, title: 'Contacter par', message: 'Choisissez.', confirmLabel: 'Téléphone', cancelLabel: 'Mail'),
      child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(Button), findsNWidgets(2));
  });
}
