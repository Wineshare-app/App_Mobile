import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/search_gateway.dart';

/// Un appel capturé par le transport factice.
typedef _Call = ({Uri url, Map<String, String> headers, String body});

String _hits(List<Object?> ids) => jsonEncode({
      'hits': [for (final id in ids) {'objectID': id}],
      'nbHits': ids.length,
    });

const _qid = '7dfe2ada7bca48bdd0629649df0bee07';

/// Réponse de recherche avec l'identifiant de requête d'Algolia (`clickAnalytics`) ; [queryId] `null` = absent.
String _hitsQ(List<Object?> ids, {Object? queryId = _qid}) => jsonEncode({
      'hits': [for (final id in ids) {'objectID': id}],
      'nbHits': ids.length,
      if (queryId != null) 'queryID': queryId,
    });

/// Passerelle sur un transport factice : aucun appel réseau. [reply] répond à chaque appel.
({AlgoliaSearchGateway gateway, List<_Call> calls}) _make(
  FutureOr<String> Function(_Call call) reply, {
  Duration timeout = const Duration(seconds: 1),
  DateTime Function()? clock,
  bool clickAnalytics = false,
  List<String> analyticsTags = const [],
  String? userToken,
}) {
  final calls = <_Call>[];
  final gateway = AlgoliaSearchGateway(
    appId: 'APPID',
    apiKey: 'SEARCHKEY',
    timeout: timeout,
    clock: clock,
    clickAnalytics: clickAnalytics,
    analyticsTags: analyticsTags,
    userToken: userToken,
    transport: (url, headers, body) async {
      final call = (url: url, headers: headers, body: body);
      calls.add(call);
      return reply(call);
    },
  );
  return (gateway: gateway, calls: calls);
}

void main() {
  group('AlgoliaSearchGateway — requête', () {
    test('URL, en-têtes et corps JSON de la recherche', () async {
      final t = _make((_) => _hits(['a']));

      await t.gateway.wineIds('Margaux');

      final call = t.calls.single;
      expect(call.url, Uri.parse('https://APPID-dsn.algolia.net/1/indexes/wineshare_wines/query'));
      expect(call.headers, {
        'X-Algolia-Application-Id': 'APPID',
        'X-Algolia-API-Key': 'SEARCHKEY',
        'Content-Type': 'application/json',
      });
      expect(jsonDecode(call.body), {
        'query': 'Margaux',
        'hitsPerPage': 100,
        'attributesToRetrieve': <String>[],
        'attributesToHighlight': <String>[],
        'attributesToSnippet': <String>[],
      });
    });

    test('un index par méthode', () async {
      final t = _make((_) => _hits(['a']));

      await t.gateway.establishmentIds('barav');
      await t.gateway.wineIds('barav');
      await t.gateway.userIds('barav');

      expect(t.calls.map((c) => c.url.path), [
        '/1/indexes/wineshare_establishments/query',
        '/1/indexes/wineshare_wines/query',
        '/1/indexes/wineshare_users/query',
      ]);
    });

    test('la requête est un champ JSON : guillemets, barres et espaces ne touchent ni l’URL ni le JSON', () async {
      final t = _make((_) => _hits(['a']));

      await t.gateway.userIds('  a"b/c?d=e&f  ');

      expect(t.calls.single.url.path, '/1/indexes/wineshare_users/query');
      expect(t.calls.single.url.hasQuery, isFalse);
      expect((jsonDecode(t.calls.single.body) as Map)['query'], 'a"b/c?d=e&f');
    });

    test('moins de 2 caractères après trim : null, sans appel', () async {
      final t = _make((_) => _hits(['a']));

      expect(await t.gateway.wineIds(''), isNull);
      expect(await t.gateway.wineIds('  m '), isNull);
      expect(await t.gateway.wineIds('m'), isNull);
      expect(t.calls, isEmpty);

      expect(await t.gateway.wineIds(' ma '), ['a']);
      expect(t.calls, hasLength(1));
    });
  });

  group('AlgoliaSearchGateway — réponse', () {
    test('identifiants dans l’ordre de pertinence', () async {
      final t = _make((_) => _hits(['z', 'a', 'm']));
      expect(await t.gateway.establishmentIds('cave'), ['z', 'a', 'm']);
    });

    test('réponse non fiable : seuls les identifiants texte sains sont gardés', () async {
      final t = _make((_) => _hits(['ok', 12, null, '', 'a/b', 'ok2', {'x': 1}]));
      expect(await t.gateway.wineIds('cave'), ['ok', 'ok2']);
    });

    test('au plus 100 identifiants', () async {
      final t = _make((_) => _hits([for (var i = 0; i < 150; i++) 'id$i']));
      final ids = await t.gateway.wineIds('cave');
      expect(ids, hasLength(100));
      expect(ids!.first, 'id0');
    });

    test('aucun résultat : liste vide (et non null)', () async {
      final t = _make((_) => _hits([]));
      expect(await t.gateway.wineIds('zzz'), isEmpty);
    });

    test('hits qui ne sont pas des objets : ignorés', () async {
      final t = _make((_) => jsonEncode({'hits': ['a', 3, {'objectID': 'b'}]}));
      expect(await t.gateway.wineIds('cave'), ['b']);
    });
  });

  group('AlgoliaSearchGateway — indisponible : null', () {
    test('erreur HTTP (le transport lève)', () async {
      final t = _make((_) => throw const HttpException('HTTP 403'));
      expect(await t.gateway.wineIds('cave'), isNull);
    });

    test('réseau coupé', () async {
      final t = _make((_) => throw const SocketException('offline'));
      expect(await t.gateway.wineIds('cave'), isNull);
    });

    test('JSON illisible', () async {
      final t = _make((_) => '<html>oups');
      expect(await t.gateway.wineIds('cave'), isNull);
    });

    test('JSON qui n’est pas un objet, ou sans « hits » liste (message d’erreur d’Algolia)', () async {
      expect(await _make((_) => '[1,2]').gateway.wineIds('cave'), isNull);
      expect(await _make((_) => jsonEncode({'message': 'Invalid API key', 'status': 403})).gateway.wineIds('cave'), isNull);
      expect(await _make((_) => jsonEncode({'hits': 'x'})).gateway.wineIds('cave'), isNull);
    });

    test('délai dépassé', () async {
      final t = _make((_) => Completer<String>().future, timeout: const Duration(milliseconds: 20));
      expect(await t.gateway.wineIds('cave'), isNull);
    });

    test('un échec n’est pas mis en cache : l’appel suivant réessaie', () async {
      var fail = true;
      final t = _make((_) => fail ? throw const HttpException('HTTP 500') : _hits(['a']));

      expect(await t.gateway.wineIds('cave'), isNull);
      fail = false;
      expect(await t.gateway.wineIds('cave'), ['a']);
      expect(t.calls, hasLength(2));
    });
  });

  group('AlgoliaSearchGateway — cache', () {
    test('même index et même requête normalisée (casse, espaces) : un seul appel', () async {
      final t = _make((_) => _hits(['a']));

      await t.gateway.wineIds('Cave  d’Or');
      await t.gateway.wineIds(' cave d’or ');
      await t.gateway.wineIds('CAVE D’OR');

      expect(t.calls, hasLength(1));
    });

    test('un autre index ou une autre requête : un autre appel', () async {
      final t = _make((_) => _hits(['a']));

      await t.gateway.wineIds('cave');
      await t.gateway.establishmentIds('cave');
      await t.gateway.wineIds('caves');

      expect(t.calls, hasLength(3));
    });

    test('un résultat vide est aussi gardé', () async {
      final t = _make((_) => _hits([]));
      await t.gateway.wineIds('zzz');
      await t.gateway.wineIds('zzz');
      expect(t.calls, hasLength(1));
    });

    test('le cache expire (un établissement tout neuf finit par apparaître)', () async {
      var now = DateTime(2026, 10, 19, 12);
      final t = _make((_) => _hits(['a']), clock: () => now);

      await t.gateway.wineIds('cave');
      now = now.add(kSearchCacheTtl - const Duration(seconds: 1));
      await t.gateway.wineIds('cave');
      expect(t.calls, hasLength(1));

      now = now.add(const Duration(seconds: 2));
      await t.gateway.wineIds('cave');
      expect(t.calls, hasLength(2));
    });

    test('mémoire bornée : les plus anciennes sortent', () async {
      final t = _make((_) => _hits(['a']));

      for (var i = 0; i < kSearchCacheMax + 1; i++) {
        await t.gateway.wineIds('requete $i');
      }
      expect(t.calls, hasLength(kSearchCacheMax + 1));

      await t.gateway.wineIds('requete $kSearchCacheMax'); // la dernière : en cache
      expect(t.calls, hasLength(kSearchCacheMax + 1));
      await t.gateway.wineIds('requete 0'); // la première : sortie
      expect(t.calls, hasLength(kSearchCacheMax + 2));
    });

    test('la liste en cache ne peut pas être modifiée par l’appelant', () async {
      final t = _make((_) => _hits(['a']));
      final first = (await t.gateway.wineIds('cave'))!;
      expect(() => first.add('b'), throwsUnsupportedError);
    });
  });

  // Tableau de bord Analytics d'Algolia (CDC p.20) : taux de clics. Coupé par défaut (ANALYTICS_ENABLED).
  group('AlgoliaSearchGateway — évènements de clic (Analytics)', () {
    String reply(_Call c) => c.url.host == kInsightsHost ? '{"status":200,"message":"OK"}' : _hitsQ(['a', 'b', 'c']);
    List<_Call> insights(List<_Call> calls) => [for (final c in calls) if (c.url.host == kInsightsHost) c];

    test('par défaut : la recherche ne demande ni clickAnalytics ni étiquettes, et un clic n’envoie rien', () async {
      final t = _make(reply);

      await t.gateway.establishmentIds('barav');
      await t.gateway.clicked(index: kEstablishmentsIndex, query: 'barav', objectId: 'b');

      final body = jsonDecode(t.calls.single.body) as Map;
      expect(body.containsKey('clickAnalytics'), isFalse);
      expect(body.containsKey('analyticsTags'), isFalse);
      expect(t.calls, hasLength(1));
    });

    test('actif : la recherche demande clickAnalytics et porte ses étiquettes', () async {
      final t = _make(reply, clickAnalytics: true, analyticsTags: ['client', 'ios']);

      await t.gateway.wineIds('margaux');

      final body = jsonDecode(t.calls.single.body) as Map;
      expect(body['clickAnalytics'], isTrue);
      expect(body['analyticsTags'], ['client', 'ios']);
    });

    test('un clic envoie un évènement click à Insights : position 1-basée dans l’ordre d’Algolia', () async {
      final t = _make(reply, clickAnalytics: true, userToken: 'tok-1');
      await t.gateway.establishmentIds('barav');

      await t.gateway.clicked(index: kEstablishmentsIndex, query: 'barav', objectId: 'b');

      final call = insights(t.calls).single;
      expect(call.url, Uri.parse('https://insights.algolia.io/1/events'));
      expect(call.headers, {
        'X-Algolia-Application-Id': 'APPID',
        'X-Algolia-API-Key': 'SEARCHKEY',
        'Content-Type': 'application/json',
      });
      expect(jsonDecode(call.body), {
        'events': [
          {
            'eventType': 'click',
            'eventName': 'Search Result Clicked',
            'index': 'wineshare_establishments',
            'userToken': 'tok-1',
            'queryID': _qid,
            'objectIDs': ['b'],
            'positions': [2],
          },
        ],
      });
    });

    test('la requête est comparée normalisée (casse, espaces)', () async {
      final t = _make(reply, clickAnalytics: true);
      await t.gateway.wineIds('Cave  d’Or');

      await t.gateway.clicked(index: kWinesIndex, query: '  CAVE d’or ', objectId: 'a');

      expect(insights(t.calls), hasLength(1));
    });

    test('une réponse tirée du cache garde l’identifiant de requête d’origine : aucune nouvelle recherche', () async {
      final t = _make(reply, clickAnalytics: true);
      await t.gateway.wineIds('cave');
      await t.gateway.wineIds('cave'); // cache

      await t.gateway.clicked(index: kWinesIndex, query: 'cave', objectId: 'c');

      expect(t.calls.where((c) => c.url.host != kInsightsHost), hasLength(1));
      expect((jsonDecode(insights(t.calls).single.body) as Map)['events'][0]['positions'], [3]);
    });

    group('rien n’est envoyé', () {
      Future<void> check(
        String why, {
        bool search = true,
        bool enabled = true,
        Object? queryId = _qid,
        String index = kEstablishmentsIndex,
        String query = 'barav',
        String objectId = 'b',
      }) async {
        final t = _make(
          (c) => c.url.host == kInsightsHost ? '{"status":200,"message":"OK"}' : _hitsQ(['a', 'b', 'c'], queryId: queryId),
          clickAnalytics: enabled,
        );
        if (search) await t.gateway.establishmentIds('barav');
        await t.gateway.clicked(index: index, query: query, objectId: objectId);
        expect(insights(t.calls), isEmpty, reason: why);
      }

      test('aucune recherche faite', () => check('pas de réponse', search: false));
      test('évènements coupés', () => check('coupé', enabled: false));
      test('la requête n’est plus celle de la dernière réponse', () => check('texte changé', query: 'autre'));
      test('l’objet n’était pas dans les résultats', () => check('objet inconnu', objectId: 'zzz'));
      test('un autre index que celui de la recherche', () => check('autre index', index: kWinesIndex));
      test('réponse sans identifiant de requête', () => check('sans queryID', queryId: null));
      test('identifiant de requête mal formé (Insights rejetterait tout l’envoi)', () => check('queryID invalide', queryId: 'pas-hexa'));
    });

    test('la dernière réponse d’un index prime : un clic sur l’ancienne requête est ignoré', () async {
      final t = _make(reply, clickAnalytics: true);
      await t.gateway.wineIds('cave');
      await t.gateway.wineIds('bar');

      await t.gateway.clicked(index: kWinesIndex, query: 'cave', objectId: 'a');

      expect(insights(t.calls), isEmpty);
    });

    test('un échec d’envoi ne lève pas et ne gêne pas la recherche suivante', () async {
      final t = _make((c) => c.url.host == kInsightsHost ? throw const HttpException('HTTP 422') : _hitsQ(['a']), clickAnalytics: true);
      await t.gateway.wineIds('cave');

      await t.gateway.clicked(index: kWinesIndex, query: 'cave', objectId: 'a'); // ne lève pas

      expect(await t.gateway.wineIds('cave autre'), ['a']);
    });

    test('jeton utilisateur : aléatoire, accepté par Algolia, stable pour une passerelle', () async {
      Future<List<String>> tokens() async {
        final t = _make(reply, clickAnalytics: true);
        await t.gateway.wineIds('cave');
        await t.gateway.clicked(index: kWinesIndex, query: 'cave', objectId: 'a');
        await t.gateway.clicked(index: kWinesIndex, query: 'cave', objectId: 'b');
        return [for (final c in insights(t.calls)) (jsonDecode(c.body) as Map)['events'][0]['userToken'] as String];
      }

      final first = await tokens();
      final second = await tokens();

      expect(first, hasLength(2));
      expect(first[0], first[1]);
      expect(first[0], matches(RegExp(r'^[A-Za-z0-9_=/+-]{1,128}$')));
      expect(second[0], isNot(first[0]));
    });
  });

  group('NoSearchGateway', () {
    test('toujours indisponible', () async {
      const gateway = NoSearchGateway();
      expect(await gateway.establishmentIds('barav'), isNull);
      expect(await gateway.wineIds('barav'), isNull);
      expect(await gateway.userIds('barav'), isNull);
    });

    test('un clic ne fait rien', () async {
      await const NoSearchGateway().clicked(index: kWinesIndex, query: 'barav', objectId: 'a');
    });
  });

  group('searchGatewayFor / searchGatewayProvider', () {
    test('identifiant ou clé vide : repli (NoSearchGateway)', () {
      expect(searchGatewayFor('', ''), isA<NoSearchGateway>());
      expect(searchGatewayFor('APPID', ''), isA<NoSearchGateway>());
      expect(searchGatewayFor('', 'KEY'), isA<NoSearchGateway>());
    });

    test('les deux renseignés : Algolia', () {
      expect(searchGatewayFor('APPID', 'KEY'), isA<AlgoliaSearchGateway>());
    });

    test('évènements de clic : coupés sans --dart-define=ANALYTICS_ENABLED=true, actifs si demandé', () {
      expect((searchGatewayFor('APPID', 'KEY') as AlgoliaSearchGateway).clickAnalytics, isFalse);
      expect((searchGatewayFor('APPID', 'KEY', analytics: true) as AlgoliaSearchGateway).clickAnalytics, isTrue);
    });

    test('les recherches portent les étiquettes « client » et la plateforme', () {
      final tags = (searchGatewayFor('APPID', 'KEY') as AlgoliaSearchGateway).analyticsTags;
      expect(tags.first, 'client');
      expect(tags, hasLength(2));
    });

    test('sans --dart-define (tests, CI) : le fournisseur donne le repli', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(searchGatewayProvider), isA<NoSearchGateway>());
    });
  });

  // Transport réel de dart:io, contre un serveur local sur la boucle locale : jamais Algolia.
  group('dartIoPost (serveur local)', () {
    late HttpServer server;
    late Uri url;
    final seen = <({String method, String? key, String? type, int? length, String body})>[];

    Future<void> serve(int status, String Function() body) async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      url = Uri(scheme: 'http', host: server.address.address, port: server.port, path: '/1/indexes/x/query');
      server.listen((req) async {
        seen.add((
          method: req.method,
          key: req.headers.value('X-Algolia-API-Key'),
          type: req.headers.contentType?.mimeType,
          length: req.contentLength,
          body: await utf8.decoder.bind(req).join(),
        ));
        req.response.statusCode = status;
        req.response.write(body());
        await req.response.close();
      });
    }

    setUp(seen.clear);
    tearDown(() => server.close(force: true));

    test('POST du corps JSON avec les en-têtes, renvoie le corps de la réponse', () async {
      await serve(200, () => '{"hits":[]}');

      final out = await dartIoPost(url, {'X-Algolia-API-Key': 'k', 'Content-Type': 'application/json'}, '{"query":"é"}');

      expect(out, '{"hits":[]}');
      // 14 octets : « é » en prend 2 en UTF-8.
      expect(seen.single, (method: 'POST', key: 'k', type: 'application/json', length: 14, body: '{"query":"é"}'));
    });

    test('statut hors 200 : lève', () async {
      await serve(403, () => '{"message":"Invalid API key"}');
      await expectLater(dartIoPost(url, const {}, '{}'), throwsA(isA<HttpException>()));
    });

    test('réponse démesurée : lève', () async {
      await serve(200, () => 'x' * (kSearchMaxResponseBytes + 1));
      await expectLater(dartIoPost(url, const {}, '{}'), throwsA(isA<FormatException>()));
    });
  });
}
