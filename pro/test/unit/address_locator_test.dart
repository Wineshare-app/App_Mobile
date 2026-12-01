import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:wineshare_pro/repository/address_locator.dart';

Location _at(double lat, double lng) => Location(latitude: lat, longitude: lng, timestamp: DateTime.utc(2026));

/// Le géocodeur de la plateforme (CLGeocoder / Geocoder) est impossible en test : `GeocodingAddressLocator` reçoit ses
/// deux appels en paramètres. Ce qui s'y teste : la garde pure des bornes, et la vérification du pays, car le géocodeur
/// iOS DEVINE au lieu de refuser (« xqzjw vkptr 99999 zzzzq » est tombé dans le désert de Mojave, 35,14 / -116,10).
void main() {
  group('GeocodingAddressLocator', () {
    GeocodingAddressLocator locator({
      List<Location>? found,
      String? country = 'FR',
      String? locality,
      String? postalCode,
      String? area,
      String? subArea,
      bool reverseThrows = false,
      bool noPlacemark = false,
      List<String>? calls,
    }) =>
        GeocodingAddressLocator(
          forward: (address) async {
            calls?.add('forward:$address');
            return found ?? [_at(48.8652, 2.3632)];
          },
          reverse: (lat, lng) async {
            calls?.add('reverse');
            if (reverseThrows) throw Exception('géocodage inverse impossible');
            return noPlacemark ? [] : [Placemark(isoCountryCode: country, locality: locality, postalCode: postalCode, administrativeArea: area, subAdministrativeArea: subArea)];
          },
        );

    test('une adresse en France est localisée', () async {
      final found = await locator().locate('6 rue Charles-François Dupuis, Paris 3e');
      expect((lat: found!.lat, lng: found.lng), (lat: 48.8652, lng: 2.3632));
    });

    test('ville, code postal et région viennent du MÊME géocodage inverse (aucun appel de plus)', () async {
      final calls = <String>[];
      final found = await locator(locality: 'Paris', postalCode: '75003', area: 'Île-de-France', calls: calls).locate('6 rue X');
      expect(found!.city, 'Paris 3e');
      expect(found.postalCode, '75003');
      expect(found.region, 'Île-de-France');
      expect(calls, ['forward:6 rue X', 'reverse']);
    });

    test('le département vient du MÊME géocodage inverse (sous-zone administrative), rogné ; le pays est « France »', () async {
      final calls = <String>[];
      final found = await locator(locality: 'Lyon', postalCode: '69002', area: 'Auvergne-Rhône-Alpes', subArea: '  Rhône ', calls: calls).locate('1 place Bellecour');
      expect(found!.department, 'Rhône');
      expect(found.country, 'France');
      expect(calls, ['forward:1 place Bellecour', 'reverse'], reason: 'aucun appel de plus');
    });

    test('sans sous-zone (absente ou vide) : department null, jamais une chaîne vide ; le pays reste « France »', () async {
      for (final sub in [null, '', '   ']) {
        final found = await locator(locality: 'Lyon', postalCode: '69002', subArea: sub).locate('1 place Bellecour');
        expect(found!.department, isNull, reason: 'sous-zone : "$sub"');
        expect(found.country, 'France', reason: 'sous-zone : "$sub"');
      }
    });

    test('un territoire d\'outre-mer a aussi « France » pour pays (la Réunion est « RE » pour le géocodeur)', () async {
      final found = await locator(country: 'RE', locality: 'Saint-Denis', postalCode: '97400', area: 'La Réunion', subArea: 'La Réunion').locate('rue Juliette Dodu');
      expect(found!.country, 'France');
      expect(found.department, 'La Réunion');
    });

    test('hors arrondissements : la commune telle quelle, valeurs rognées', () async {
      final found = await locator(locality: '  Bordeaux ', postalCode: ' 33000 ', area: ' Nouvelle-Aquitaine ').locate('1 rue X');
      expect(found!.city, 'Bordeaux');
      expect(found.postalCode, '33000');
      expect(found.region, 'Nouvelle-Aquitaine');
    });

    test('valeurs absentes, vides ou blanches : null, jamais une chaîne vide', () async {
      for (final blank in [null, '', '   ']) {
        final found = await locator(locality: blank, postalCode: blank, area: blank).locate('1 rue X');
        expect(found, isNotNull, reason: 'la position seule suffit à localiser');
        expect(found!.city, isNull);
        expect(found.postalCode, isNull);
        expect(found.region, isNull);
      }
    });

    test('un champ fourni seul est transmis, les autres restent null', () async {
      final found = await locator(postalCode: '69002').locate('1 rue X');
      expect(found!.postalCode, '69002');
      expect(found.city, isNull);
      expect(found.region, isNull);
    });

    test('les territoires d\'outre-mer comptent (Réunion, Guadeloupe, Polynésie…)', () async {
      for (final c in ['RE', 'GP', 'MQ', 'GF', 'YT', 'PF', 'NC']) {
        expect(await locator(country: c).locate('1 rue de la Mer'), isNotNull, reason: c);
      }
    });

    test('hors des pays pris en charge : non localisée (le géocodeur iOS devine une position lointaine)', () async {
      expect(await locator(country: 'US', found: [_at(35.1428, -116.1051)]).locate('xqzjw vkptr 99999 zzzzq'), isNull);
      expect(await locator(country: 'DE', locality: 'Berlin', postalCode: '10117', area: 'Berlin').locate('Unter den Linden 1'), isNull);
    });

    test('pays illisible ou absent : non localisée', () async {
      expect(await locator(country: null).locate('1 rue X'), isNull);
      expect(await locator(country: '').locate('1 rue X'), isNull);
    });

    test('vérification du pays impossible (aucun résultat, ou exception) : non localisée, jamais écrite à l\'aveugle', () async {
      expect(await locator(noPlacemark: true).locate('1 rue X'), isNull);
      expect(await locator(reverseThrows: true).locate('1 rue X'), isNull);
    });

    test('aucun résultat du géocodeur, ou exception : non localisée', () async {
      expect(await locator(found: const []).locate('1 rue X'), isNull);
      final boom = GeocodingAddressLocator(forward: (_) async => throw Exception('hors-ligne'), reverse: (lat, lng) async => []);
      expect(await boom.locate('1 rue X'), isNull);
    });

    test('position hors bornes : non localisée, sans même vérifier le pays', () async {
      final calls = <String>[];
      expect(await locator(found: [_at(95, 2)], calls: calls).locate('1 rue X'), isNull);
      expect(calls, ['forward:1 rue X']);
    });

    test('adresse blanche : aucun appel', () async {
      final calls = <String>[];
      expect(await locator(calls: calls).locate('   '), isNull);
      expect(await locator(calls: calls).locate(''), isNull);
      expect(calls, isEmpty);
    });

    test('l\'adresse est rognée avant d\'être envoyée', () async {
      final calls = <String>[];
      await locator(calls: calls).locate('  1 rue X  ');
      expect(calls.first, 'forward:1 rue X');
    });
  });

  group('cityLabel', () {
    test('Paris : « Paris Ne » d\'après le code postal, « 1er » pour 1', () {
      expect(cityLabel('Paris', '75003'), 'Paris 3e');
      expect(cityLabel('Paris', '75001'), 'Paris 1er');
      expect(cityLabel('Paris', '75011'), 'Paris 11e');
      expect(cityLabel('Paris', '75020'), 'Paris 20e');
      expect(cityLabel('Paris', '75116'), 'Paris 16e', reason: '75116 est le 16e (partie ouest)');
    });

    test('Lyon : 69001 à 69009', () {
      expect(cityLabel('Lyon', '69002'), 'Lyon 2e');
      expect(cityLabel('Lyon', '69001'), 'Lyon 1er');
      expect(cityLabel('Lyon', '69009'), 'Lyon 9e');
    });

    test('Marseille : 13001 à 13016', () {
      expect(cityLabel('Marseille', '13001'), 'Marseille 1er');
      expect(cityLabel('Marseille', '13016'), 'Marseille 16e');
    });

    test('la commune compare sans casse ni accents, et rognée', () {
      expect(cityLabel(' PARIS ', '75003'), 'Paris 3e');
      expect(cityLabel('lyon', '69003'), 'Lyon 3e');
    });

    test('la commune doit correspondre au code postal : Villeurbanne en 69001 ne devient pas « Lyon 1er »', () {
      expect(cityLabel('Villeurbanne', '69001'), 'Villeurbanne');
      expect(cityLabel('Paris', '69001'), 'Paris');
    });

    test('hors des plages d\'arrondissements : la commune telle quelle', () {
      expect(cityLabel('Bordeaux', '33000'), 'Bordeaux');
      expect(cityLabel('Paris', '75000'), 'Paris');
      expect(cityLabel('Paris', '75021'), 'Paris');
      expect(cityLabel('Lyon', '69010'), 'Lyon');
      expect(cityLabel('Marseille', '13017'), 'Marseille');
      expect(cityLabel('Paris', '75117'), 'Paris');
    });

    test('code postal absent, vide ou illisible : la commune brute rognée', () {
      expect(cityLabel(' Paris ', null), 'Paris');
      expect(cityLabel('Paris', ''), 'Paris');
      expect(cityLabel('Paris', '   '), 'Paris');
      expect(cityLabel('Paris', 'abc'), 'Paris');
    });

    test('commune absente ou vide : null, jamais une chaîne vide', () {
      expect(cityLabel(null, '75003'), isNull);
      expect(cityLabel('', '75003'), isNull);
      expect(cityLabel('   ', '75003'), isNull);
      expect(cityLabel(null, null), isNull);
    });
  });

  group('validPosition', () {
    test('une position dans les bornes passe telle quelle', () {
      expect(validPosition(48.8651, 2.3799), (lat: 48.8651, lng: 2.3799));
      expect(validPosition(-33.86, -151.2), (lat: -33.86, lng: -151.2));
    });

    test('les bornes sont incluses', () {
      expect(validPosition(90, 180), (lat: 90.0, lng: 180.0));
      expect(validPosition(-90, -180), (lat: -90.0, lng: -180.0));
      expect(validPosition(0, 0), (lat: 0.0, lng: 0.0));
    });

    test('hors bornes : refusée', () {
      expect(validPosition(90.0001, 0), isNull);
      expect(validPosition(-90.0001, 0), isNull);
      expect(validPosition(0, 180.0001), isNull);
      expect(validPosition(0, -180.0001), isNull);
    });

    test('non finie : refusée', () {
      expect(validPosition(double.nan, 0), isNull);
      expect(validPosition(0, double.nan), isNull);
      expect(validPosition(double.infinity, 0), isNull);
      expect(validPosition(0, double.negativeInfinity), isNull);
    });
  });
}
