import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final _event = EventModel(
  id: 'e1', title: 'Soirée dégustation Bordeaux', category: EventCategory.soiree,
  establishmentName: 'Le Barav', city: 'Paris 3e', startAt: DateTime(2026, 6, 14, 19),
);

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 333, child: child))));

void main() {
  testWidgets('ligne : titre, date, lieu court et pastille de catégorie', (tester) async {
    await tester.pumpWidget(host(WsEventRow(event: _event, dateLabel: 'Sam. 14 juin · 19h00', categoryLabel: 'Soirée')));
    expect(find.text('Soirée dégustation Bordeaux'), findsOneWidget);
    expect(find.text('Sam. 14 juin · 19h00'), findsOneWidget);
    expect(find.text('Le Barav, Paris 3e'), findsOneWidget);
    expect(find.text('Soirée'), findsOneWidget);
  });

  testWidgets('onTap appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsEventRow(event: _event, dateLabel: 'Sam. 14 juin', categoryLabel: 'Soirée', onTap: () => called = true)));
    await tester.tap(find.text('Soirée dégustation Bordeaux'));
    expect(called, true);
  });
}
