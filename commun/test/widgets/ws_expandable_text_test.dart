import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  const long = 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Phasellus rutrum pulvinar ultricies. Etiam nec tincidunt velit vitae, mollis ante. Sed do eiusmod tempor incididunt ut labore.';
  Widget host(String text) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 300, child: WsExpandableText(text, readMoreLabel: 'Lire plus…')))));

  testWidgets('texte court : pas de lien', (tester) async {
    await tester.pumpWidget(host('Court.'));
    expect(find.textContaining('Lire plus…'), findsNothing);
  });

  testWidgets('texte long : lien, tap → texte complet', (tester) async {
    await tester.pumpWidget(host(long));
    expect(find.textContaining('Lire plus…'), findsOneWidget);
    await tester.tap(find.byType(WsExpandableText));
    await tester.pump();
    expect(find.textContaining('Lire plus…'), findsNothing);
    expect(find.text(long), findsOneWidget);
  });

  testWidgets('onExpand : appelé au tap sur « Lire plus… » (synchronise une copie externe, I1 client)', (tester) async {
    var expanded = false;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(
        body: SizedBox(width: 300, child: WsExpandableText(long, readMoreLabel: 'Lire plus…', onExpand: () => expanded = true))))));
    expect(expanded, isFalse);
    await tester.tap(find.byType(WsExpandableText));
    await tester.pump();
    expect(expanded, isTrue);
  });
}
