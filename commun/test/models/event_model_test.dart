import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _seed({int capacity = 30, int registered = 22, bool free = false, int vipCost = 50, String category = 'soiree'}) => {
      'id': 'soiree-degustation-bordeaux',
      'title': 'Soirée dégustation Bordeaux',
      'category': category,
      'establishmentId': 'le-barav',
      'establishmentName': 'Le Barav',
      'city': 'Paris 3e',
      'address': '6 rue Dupuis, Paris 3e',
      'startAt': Timestamp.fromDate(DateTime(2026, 6, 14, 19)),
      'endAt': Timestamp.fromDate(DateTime(2026, 6, 14, 22)),
      'capacity': capacity,
      'registeredCount': registered,
      'partner': true,
      'vipCost': vipCost,
      'free': free,
      'description': 'Une soirée d\'exception.',
      'image': 'https://x/y.jpg',
    };

void main() {
  test('EventModel lit le layout du seed', () {
    final e = EventModel.fromJson(_seed());
    expect(e.category, EventCategory.soiree);
    expect(e.startAt, DateTime(2026, 6, 14, 19));
    expect(e.seatsLeft, 8); // « 8 places restantes » de la maquette
    expect(e.isFull, false);
    expect(e.costsPoints, true);
    expect(e.venue, 'Le Barav, 6 rue Dupuis, Paris 3e');
    expect(e.venueShort, 'Le Barav, Paris 3e');
    expect(e.isPast(DateTime(2026, 6, 15)), true);
    expect(e.isPast(DateTime(2026, 6, 1)), false);
  });

  test('gratuit : ne coûte pas de points même si vipCost traîne', () {
    expect(EventModel.fromJson(_seed(free: true, vipCost: 30)).costsPoints, false);
    expect(EventModel.fromJson(_seed(free: true, vipCost: 0)).costsPoints, false);
  });

  test('complet : places restantes jamais négatives', () {
    final e = EventModel.fromJson(_seed(capacity: 100, registered: 120));
    expect(e.seatsLeft, 0);
    expect(e.isFull, true);
  });

  test('catégorie inconnue et champs absents ne cassent pas la lecture', () {
    final e = EventModel.fromJson({'id': 'x', 'title': 'X', 'category': 'brunch'});
    expect(e.category, EventCategory.unknown);
    expect(e.seatsLeft, 0);
    expect(e.venue, '');
    expect(e.isPast(DateTime(2026, 6, 1)), false);
  });

  test('prix payé sur place : entier lu en double, décimal conservé, absent = null', () {
    final a = EventModel.fromJson({'id': 'x', 'title': 'X', 'paidOnSite': true, 'onSitePrice': 15});
    expect(a.paidOnSite, true);
    expect(a.onSitePrice, 15.0);
    expect(EventModel.fromJson({'id': 'x', 'title': 'X', 'paidOnSite': true, 'onSitePrice': 12.5}).onSitePrice, 12.5);
    final b = EventModel.fromJson({'id': 'x', 'title': 'X'});
    expect(b.paidOnSite, null);
    expect(b.onSitePrice, null);
  });

  group('registrationUrl', () {
    EventModel ev(Object? v) => EventModel.fromJson({'id': 'x', 'title': 'X', 'registrationUrl': v});

    test('absent = null, aucun Uri', () {
      final e = EventModel.fromJson({'id': 'x', 'title': 'X'});
      expect(e.registrationUrl, null);
      expect(e.registrationUri, null);
    });

    test('https valide : lu et rendu en Uri', () {
      final e = ev('https://billetterie.example.com/soiree?a=1');
      expect(e.registrationUrl, 'https://billetterie.example.com/soiree?a=1');
      expect(e.registrationUri, Uri.parse('https://billetterie.example.com/soiree?a=1'));
    });

    test('http, autre schéma, vide, mal formé, sans hôte, trop long : aucun Uri', () {
      for (final v in ['http://example.com', 'HTTPS://example.com', 'Https://example.com', 'javascript:alert(1)', 'ftp://example.com', '', '   ', 'https://', 'https://exa mple.com', 'https://[', 'pas un lien']) {
        expect(ev(v).registrationUri, null, reason: v);
      }
      expect(ev('https://example.com/${'a' * 500}').registrationUri, null);
      expect(ev('https://example.com/${'a' * (500 - 'https://example.com/'.length)}').registrationUri, isNotNull);
    });

    test('type inattendu en base : l\'évènement reste lisible, sans lien', () {
      for (final v in [42, true, ['https://example.com'], {'a': 1}]) {
        final e = ev(v);
        expect(e.title, 'X');
        expect(e.registrationUrl, null);
        expect(e.registrationUri, null);
      }
    });
  });
}
