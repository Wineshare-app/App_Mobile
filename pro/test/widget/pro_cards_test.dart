import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement, pour charger les vrais libellés sans monter
// un widget `EasyLocalization` (qui exigerait un chargement d'assets asynchrone).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/view/widget/pro_event_card.dart';
import 'package:wineshare_pro/view/widget/pro_promo_card.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';

/// Les VRAIS libellés, chargés depuis `fr-FR.json` : sans ça `.tr()` rend la clé, les libellés
/// font trois fois leur largeur et le test mesure une mise en page qui n'existe pas. Effet de
/// bord voulu : une clé absente du JSON fait échouer l'assertion sur le texte français.
void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: SizedBox(width: 333, child: child)));

EventModel _event({DateTime? startAt}) => EventModel(
      id: 'e1',
      title: 'Soirée dégustation Bordeaux',
      capacity: 30,
      registeredCount: 22,
      startAt: startAt ?? DateTime(2026, 6, 14, 19),
    );

ProPromotion _promo({DateTime? startAt, DateTime? validUntil}) => ProPromotion(
      id: 'p1',
      title: '-30% sur les vins nature',
      discountType: PromoDiscountType.percent,
      discountValue: 30,
      startAt: startAt,
      validUntil: validUntil ?? DateTime(2026, 6, 30),
    );

void main() {
  setUpAll(_loadFr);

  group('ProEventCard', () {
    testWidgets('pastille, titre et les deux liens', (tester) async {
      await tester.pumpWidget(_host(ProEventCard(event: _event(), onEdit: () {}, onDelete: () {})));
      expect(find.text('14'), findsOneWidget);
      expect(find.text('Soirée dégustation Bordeaux'), findsOneWidget);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Supprimer'), findsOneWidget);
      // Pas de menu « ⋯ » : la maquette le dessine mais ne l'ouvre jamais.
      expect(find.byType(PopupMenuButton<dynamic>), findsNothing);
    });

    testWidgets('onEdit et onDelete partent', (tester) async {
      var edited = false, deleted = false;
      await tester.pumpWidget(_host(ProEventCard(
        event: _event(),
        onEdit: () => edited = true,
        onDelete: () => deleted = true,
      )));
      await tester.tap(find.text('Modifier'));
      await tester.tap(find.text('Supprimer'));
      expect((edited, deleted), (true, true));
    });

    testWidgets('mois long : la pastille ne déborde pas', (tester) async {
      // « SEPT. » (septembre abrégé), dans une pastille de 39 dp.
      // Sans le `FittedBox` le texte sort du cadre blanc — dépassement constaté côté client.
      await tester.pumpWidget(_host(ProEventCard(
        event: _event(startAt: DateTime(2026, 9, 14, 19)),
        onEdit: () {},
        onDelete: () {},
      )));
      expect(tester.takeException(), isNull);

      // `getRect` applique la transformation du `FittedBox` : c'est bien la taille PEINTE.
      final badge = tester.getRect(find.ancestor(of: find.byType(FittedBox), matching: find.byType(Container)).first);
      final month = tester.getRect(find.text('SEPT.'));
      expect(month.width, lessThanOrEqualTo(badge.width));
      expect(badge.left, lessThanOrEqualTo(month.left));
      expect(badge.right, greaterThanOrEqualTo(month.right));
    });

    testWidgets('sans date : ni pastille ni ligne de date, pas de crash', (tester) async {
      await tester.pumpWidget(_host(ProEventCard(
        event: const EventModel(id: 'e1', title: 'Sans date', capacity: 10),
        onEdit: () {},
        onDelete: () {},
      )));
      expect(tester.takeException(), isNull);
      expect(find.byType(FittedBox), findsNothing);
    });
  });

  group('ProPromoCard', () {
    testWidgets('badge dérivé, titre et liens', (tester) async {
      var edited = false, deleted = false;
      await tester.pumpWidget(_host(ProPromoCard(
        promo: _promo(),
        now: DateTime(2026, 6, 1),
        onEdit: () => edited = true,
        onDelete: () => deleted = true,
      )));
      expect(find.text('-30%'), findsOneWidget);
      expect(find.text('-30% sur les vins nature'), findsOneWidget);
      expect(find.text("Jusqu'au 30 juin"), findsOneWidget);
      await tester.tap(find.text('Modifier'));
      await tester.tap(find.text('Supprimer'));
      expect((edited, deleted), (true, true));
    });

    testWidgets('la chip de statut suit les dates', (tester) async {
      Future<void> pump(DateTime now) => tester.pumpWidget(_host(ProPromoCard(
            promo: _promo(startAt: DateTime(2026, 6, 20), validUntil: DateTime(2026, 6, 30)),
            now: now,
            onEdit: () {},
            onDelete: () {},
          )));

      await pump(DateTime(2026, 6, 1));
      expect(find.text('Programmée'), findsOneWidget);

      await pump(DateTime(2026, 6, 25));
      expect(find.text('Active'), findsOneWidget);

      // Cas des 3 promotions du seed, toutes passées : « Active » serait un mensonge.
      await pump(DateTime(2026, 9, 22));
      expect(find.text('Expirée'), findsOneWidget);
    });

    testWidgets('sans discountType (documents du seed) : aucune pastille rouge', (tester) async {
      await tester.pumpWidget(_host(ProPromoCard(
        promo: const ProPromotion(id: 'p1', title: '2 bouteilles = 1 offerte'),
        now: DateTime(2026, 6, 1),
        onEdit: () {},
        onDelete: () {},
      )));
      expect(tester.takeException(), isNull);
      expect(find.text('2 bouteilles = 1 offerte'), findsOneWidget);
      expect(find.text('2+1'), findsNothing);
    });
  });

  group('QuotaBanner', () {
    testWidgets('chaque bandeau annonce ce qu\'il limite', (tester) async {
      await tester.pumpWidget(_host(Column(children: [QuotaBanner.events(), QuotaBanner.promotions()])));
      // La coquille de p-083 (« autant de promotion » dans le bandeau des ÉVÈNEMENTS) n'est pas
      // reprise : chacun annonce ce qu'il limite.
      expect(find.textContaining("autant d’évènements"), findsOneWidget);
      expect(find.textContaining('autant de promotions'), findsOneWidget);
      expect(find.textContaining("Création d'évènement limitée à 3."), findsOneWidget);
      expect(find.textContaining('Création de promotion limitée à 3.'), findsOneWidget);
      expect(find.textContaining('Passez à l’offre Premium'), findsNWidgets(2));
    });
  });
}
