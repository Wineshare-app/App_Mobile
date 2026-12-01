import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/repository/address_suggester.dart';

/// Une entité de l'API Adresse (GeoJSON : coordonnées dans l'ordre [longitude, latitude]).
Map<String, dynamic> _feature({
  Object? label = '6 Rue Charles-François Dupuis 75003 Paris',
  Object? postcode = '75003',
  Object? city = 'Paris',
  Object? context = '75, Paris, Île-de-France',
  Object? coordinates = const [2.3632, 48.86518],
}) =>
    {
      'type': 'Feature',
      'geometry': {'type': 'Point', 'coordinates': coordinates},
      'properties': {'label': label, 'postcode': postcode, 'city': city, 'context': context},
    };

String _body(List<Map<String, dynamic>> features) => jsonEncode({'type': 'FeatureCollection', 'features': features});

/// Le réseau est impossible en test : `AddressSuggester` reçoit son transport en paramètre.
void main() {
  group('AddressSuggester', () {
    AddressSuggester suggester(String body, {List<Uri>? calls}) => AddressSuggester(transport: (url) async {
          calls?.add(url);
          return body;
        });

    test('une suggestion porte le libellé, la position, la commune, le code postal et la région', () async {
      final found = await suggester(_body([_feature()])).suggest('6 rue charles');
      final s = found.single;
      expect(s.label, '6 Rue Charles-François Dupuis 75003 Paris');
      expect((lat: s.located.lat, lng: s.located.lng), (lat: 48.86518, lng: 2.3632)); // longitude en premier dans le GeoJSON
      expect(s.located.postalCode, '75003');
      expect(s.located.region, 'Île-de-France');
      expect(s.located.department, 'Paris');
      expect(s.located.country, 'France');
    });

    test('le département est le deuxième segment du contexte, y compris pour un territoire à deux segments', () async {
      final rhone = _feature(label: '1 Place Bellecour 69002 Lyon', postcode: '69002', city: 'Lyon', context: '69, Rhône, Auvergne-Rhône-Alpes');
      final reunion = _feature(label: 'Rue Juliette Dodu 97400 Saint-Denis', postcode: '97400', city: 'Saint-Denis', context: '974, La Réunion');
      final found = await suggester(_body([rhone, reunion])).suggest('place');
      expect(found.map((s) => s.located.department), ['Rhône', 'La Réunion']);
    });

    test('un contexte sans département (absent, vide, un seul segment, non textuel) : department null, le pays reste « France »', () async {
      for (final context in [null, '', '  ', '75', 42]) {
        final found = await suggester(_body([_feature(context: context)])).suggest('6 rue charles');
        expect(found.single.located.department, isNull, reason: 'contexte : $context');
        expect(found.single.located.region, isNull, reason: 'un code seul n\'est pas une région, contexte : $context');
        expect(found.single.located.country, 'France', reason: 'contexte : $context');
      }
    });

    test('la commune suit le libellé de l\'interface : « Paris 3e », pas « Paris »', () async {
      expect((await suggester(_body([_feature()])).suggest('6 rue charles')).single.located.city, 'Paris 3e');
      final lyon = _feature(label: '1 Place Bellecour 69002 Lyon', postcode: '69002', city: 'Lyon', context: '69, Rhône, Auvergne-Rhône-Alpes');
      expect((await suggester(_body([lyon])).suggest('1 place bellecour')).single.located.city, 'Lyon 2e');
      final annecy = _feature(label: '1 Rue Royale 74000 Annecy', postcode: '74000', city: 'Annecy', context: '74, Haute-Savoie, Auvergne-Rhône-Alpes');
      expect((await suggester(_body([annecy])).suggest('1 rue royale')).single.located.city, 'Annecy');
    });

    test('la région est le dernier segment du contexte, y compris pour un territoire à deux segments', () async {
      final reunion = _feature(label: 'Rue Juliette Dodu 97400 Saint-Denis', postcode: '97400', city: 'Saint-Denis', context: '974, La Réunion');
      expect((await suggester(_body([reunion])).suggest('juliette dodu')).single.located.region, 'La Réunion');
    });

    test('un contexte absent ou vide laisse la région à null, jamais une chaîne vide', () async {
      for (final context in [null, '', '  ', 42]) {
        final found = await suggester(_body([_feature(context: context)])).suggest('6 rue charles');
        expect(found.single.located.region, isNull, reason: 'contexte : $context');
      }
    });

    test('la requête : 3 caractères au moins, rognée, au plus 5 résultats, autocomplétion demandée', () async {
      final calls = <Uri>[];
      final s = suggester(_body([_feature()]), calls: calls);
      expect(await s.suggest(''), isEmpty);
      expect(await s.suggest('  ab '), isEmpty);
      expect(calls, isEmpty, reason: 'sous 3 caractères, aucun appel réseau');
      await s.suggest('  6 rue charles ');
      final url = calls.single;
      expect(url.host, 'data.geopf.fr');
      expect(url.path, '/geocodage/search/');
      expect(url.queryParameters, {'q': '6 rue charles', 'autocomplete': '1', 'limit': '5'});
    });

    test('une requête trop longue est tronquée à 200 caractères', () async {
      final calls = <Uri>[];
      await suggester(_body([_feature()]), calls: calls).suggest('a' * 500);
      expect(calls.single.queryParameters['q'], hasLength(200));
    });

    test('plus de 5 entités reçues : seules les 5 premières sont gardées', () async {
      final many = [for (var i = 0; i < 8; i++) _feature(label: 'Rue $i 75003 Paris')];
      expect(await suggester(_body(many)).suggest('rue'), hasLength(5));
    });

    test('une entité inexploitable est écartée, les autres restent', () async {
      final found = await suggester(_body([
        _feature(label: null),
        _feature(label: '   '),
        _feature(coordinates: const [2.3, 'x']),
        _feature(coordinates: const [2.3]),
        _feature(coordinates: null),
        _feature(coordinates: const [200.0, 48.8]), // longitude hors bornes
        _feature(coordinates: const [2.3, 95.0]), // latitude hors bornes
        _feature(label: 'Bonne adresse 75003 Paris'),
      ])).suggest('adresse');
      expect(found.map((s) => s.label), ['Bonne adresse 75003 Paris']);
    });

    test('code postal ou commune absents : la suggestion reste, ces champs sont null', () async {
      final found = await suggester(_body([_feature(postcode: null, city: null)])).suggest('6 rue charles');
      expect(found.single.located.postalCode, isNull);
      expect(found.single.located.city, isNull);
    });

    test('une réponse illisible, ou de la mauvaise forme, donne aucune suggestion et ne lève pas', () async {
      for (final body in ['', 'pas du json', '[]', '{}', '{"features": 3}', '{"features": [1, "a", null]}']) {
        expect(await suggester(body).suggest('6 rue charles'), isEmpty, reason: 'corps : $body');
      }
    });

    test('une panne du transport (réseau, délai, HTTP non 200) donne aucune suggestion et ne lève pas', () async {
      final down = AddressSuggester(transport: (_) async => throw Exception('hors ligne'));
      expect(await down.suggest('6 rue charles'), isEmpty);
    });
  });
}
