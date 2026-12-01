import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/view/widget/search_field.dart';

/// Barre de recherche partagée : Explorer et Mon réseau la consomment telle quelle.
void main() {
  late TextEditingController controller;
  late List<String> changes;

  setUp(() {
    controller = TextEditingController();
    changes = [];
  });
  tearDown(() => controller.dispose());

  Future<void> pump(WidgetTester tester, {VoidCallback? onFilters, ValueChanged<String>? onSubmitted, FocusNode? focusNode}) =>
      tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WsSearchField(
            controller: controller,
            hint: 'Rechercher…',
            onChanged: changes.add,
            onSubmitted: onSubmitted,
            focusNode: focusNode,
            onFilters: onFilters,
          ),
        ),
      ));

  Finder clear() => find.byIcon(WsGlyphs.close);

  testWidgets('la croix n’apparaît qu’avec du texte, puis vide le champ et prévient onChanged', (tester) async {
    await pump(tester);
    expect(find.text('Rechercher…'), findsOneWidget);
    expect(clear(), findsNothing);

    await tester.enterText(find.byType(TextField), 'margaux');
    await tester.pump();
    expect(changes, ['margaux']);
    expect(clear(), findsOneWidget);

    await tester.tap(clear());
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(changes, ['margaux', '']);
    expect(clear(), findsNothing);
  });

  testWidgets('la croix suit aussi un texte posé par le code', (tester) async {
    await pump(tester);
    controller.text = 'bar';
    await tester.pump();
    expect(clear(), findsOneWidget);
  });

  testWidgets('icône de filtres masquée sans onFilters, présente et active sinon', (tester) async {
    await pump(tester);
    expect(find.byIcon(WsGlyphs.setting4), findsNothing);

    var opened = 0;
    await pump(tester, onFilters: () => opened++);
    await tester.tap(find.byIcon(WsGlyphs.setting4));
    expect(opened, 1);
  });

  testWidgets('focusNode transmis et onSubmitted branché sur l’action « rechercher »', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    String? submitted;
    await pump(tester, focusNode: focus, onSubmitted: (v) => submitted = v);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode, same(focus));
    expect(field.textInputAction, TextInputAction.search);

    await tester.enterText(find.byType(TextField), 'vins');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(submitted, 'vins');
  });
}
