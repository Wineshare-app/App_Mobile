import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton/view/widget/legal_text.dart';

void main() {
  test('texte collé sans balise : les retours à la ligne sont conservés', () {
    expect(LegalText.toHtml('Article 1\n\nAccès & données < 18 ans'), 'Article 1<br><br>Accès &amp; données &lt; 18 ans');
  });

  test('HTML : laissé tel quel', () {
    expect(LegalText.toHtml('<h1>CGU</h1>\n<p>Texte</p>'), '<h1>CGU</h1>\n<p>Texte</p>');
  });

  testWidgets('texte long : borné par la place disponible, il défile jusqu’au bout sans déborder', (tester) async {
    final long = [for (var i = 1; i <= 200; i++) 'Article $i'].join('\n');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 430), child: LegalText(long))),
          const SizedBox(height: 200, child: Text('Continuer')),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    final view = find.byType(SingleChildScrollView);
    expect(tester.getSize(view).height, lessThanOrEqualTo(400)); // 600 de haut, moins le bas de la feuille
    final position = tester.state<ScrollableState>(find.descendant(of: view, matching: find.byType(Scrollable))).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(view, const Offset(0, -100000));
    await tester.pumpAndSettle();
    expect(position.pixels, position.maxScrollExtent);
    expect(tester.takeException(), isNull);
  });
}
