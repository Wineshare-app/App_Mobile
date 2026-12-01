import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  testWidgets('3/5 : 3 pleines, 2 vides ; tap → onChanged', (tester) async {
    double? picked;
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: WsStarRating(value: 3, onChanged: (v) => picked = v)))));
    final icons = tester.widgetList<Icon>(find.byIcon(WsGlyphs.starRoundedFilled)).toList();
    expect(icons.length, 5);
    expect(icons.where((i) => i.color == WsColor.star).length, 3);
    expect(icons.where((i) => i.color == WsColor.starEmpty).length, 2);
    await tester.tap(find.byIcon(WsGlyphs.starRoundedFilled).at(4));
    expect(picked, 5);
  });
}
