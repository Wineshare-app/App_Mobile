import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

EventModel event({bool partner = true}) => EventModel(
      id: 'e1', title: 'Soirée dégustation Bordeaux', category: EventCategory.soiree,
      establishmentName: 'Le Barav', city: 'Paris 3e', capacity: 30, registeredCount: 22,
      partner: partner, vipCost: 50, startAt: DateTime(2026, 6, 14, 19),
    );

const labels = WsEventCardLabels(
  day: '14', month: 'JUIN', category: 'Soirée', whereAndWhen: 'Le Barav, Paris 3e · 19h00',
  seats: '8 places restantes', partner: 'Partenaire', points: '50 pts VIP',
);

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 333, child: child))));

void main() {
  testWidgets('carte : date, partenaire, titre, catégorie, lieu, places et points', (tester) async {
    await tester.pumpWidget(host(WsEventCard(event: event(), labels: labels)));
    expect(find.text('14'), findsOneWidget);
    expect(find.text('JUIN'), findsOneWidget);
    expect(find.text('Partenaire'), findsOneWidget);
    expect(find.text('Soirée dégustation Bordeaux'), findsOneWidget);
    expect(find.text('Le Barav, Paris 3e · 19h00'), findsOneWidget);
    expect(find.text('8 places restantes'), findsOneWidget);
    expect(find.byType(WsVipPill), findsOneWidget);
  });

  testWidgets('non partenaire et gratuit : ni badge ni pastille de points', (tester) async {
    await tester.pumpWidget(host(WsEventCard(
      event: event(partner: false),
      labels: const WsEventCardLabels(day: '20', month: 'JUIN', category: 'Atelier', whereAndWhen: 'La Cave d\'Or, Lyon · 18h30', seats: '3 places restantes', partner: 'Partenaire'),
    )));
    expect(find.byType(WsPartnerBadge), findsNothing);
    expect(find.byType(WsVipPill), findsNothing);
    expect(find.text('3 places restantes'), findsOneWidget);
  });

  testWidgets("places restantes : texte entier quand la ligne a la place (« 20 places restan… »)", (tester) async {
    // Police Ahem (carrés) : à 450, le libellé tient dans toute la place libre de la ligne mais pas dans sa moitié.
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const seats = '20 places restantes';
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 450,
            child: WsEventCard(
              event: event(),
              labels: const WsEventCardLabels(
                day: '28', month: 'SEPTEMBRE', category: 'Salon', whereAndWhen: 'Le Barav, Paris 3e · 19h00',
                seats: seats, partner: 'Partenaire', points: '30 pts VIP',
              ),
            ),
          ),
        ),
      ),
    ));
    expect(tester.renderObject<RenderParagraph>(find.text(seats)).didExceedMaxLines, isFalse);
    expect(tester.getTopRight(find.byType(WsVipPill)).dx, closeTo(tester.getTopRight(find.byType(WsEventCard)).dx, 40), reason: 'la pastille reste à droite');
  });

  testWidgets('pastille de catégorie collée au bord droit du contenu (p-047)', (tester) async {
    await tester.pumpWidget(host(WsEventCard(event: event(), labels: labels)));
    final card = tester.getRect(find.byType(WsEventCard));
    final tag = tester.getRect(find.byType(WsEventTag));
    expect(tag.right, closeTo(card.right - formatWidth(WsDimens.eventCardPadding), 1));
  });

  testWidgets('onTap appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsEventCard(event: event(), labels: labels, onTap: () => called = true)));
    await tester.tap(find.text('Soirée dégustation Bordeaux'));
    expect(called, true);
  });
}
