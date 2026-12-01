import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  testWidgets('« 0/5 » puis tap 4e étoile → 4/5', (tester) async {
    var value = 0.0;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: StatefulBuilder(builder: (context, setState) => Scaffold(body: WsRatingRow(value: value, onChanged: (v) => setState(() => value = v)))))));
    expect(find.text('0/5'), findsOneWidget);
    await tester.tap(find.byIcon(WsGlyphs.starRoundedFilled).at(3));
    await tester.pump();
    expect(find.text('4/5'), findsOneWidget);
  });
}
