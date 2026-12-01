import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// Index Algolia (contrat avec WineShare-server : objectID = identifiant du document Firestore).
const String kEstablishmentsIndex = 'wineshare_establishments';
const String kWinesIndex = 'wineshare_wines';
const String kUsersIndex = 'wineshare_users';

/// Une recherche plus courte n'est jamais envoyée : Algolia facture chaque requête.
const int kSearchMinChars = 2;
const Duration kSearchTimeout = Duration(seconds: 4);
const Duration kSearchCacheTtl = Duration(minutes: 5);
const int kSearchCacheMax = 50;
const int kSearchMaxHits = 100;
const int kSearchMaxResponseBytes = 256 * 1024;

/// API d'évènements (Insights) d'Algolia, hôte à routage automatique vers la région de l'application.
const String kInsightsHost = 'insights.algolia.io';

/// Identifiant de requête renvoyé par Algolia avec `clickAnalytics` : 32 caractères hexadécimaux.
/// Insights rejette l'envoi ENTIER au moindre évènement invalide, d'où le contrôle du format.
final RegExp _queryIdPattern = RegExp(r'^[0-9a-f]{32}$');

/// Moteur de recherche texte : renvoie les identifiants d'objet dans l'ordre de pertinence, ou `null`
/// quand la recherche est INDISPONIBLE (pas de clé, réseau coupé, erreur, réponse illisible, requête
/// trop courte). L'appelant retombe alors sur la recherche locale d'avant Algolia ; le reste du code
/// ne connaît pas Algolia.
abstract class SearchGateway {
  Future<List<String>?> establishmentIds(String query);
  Future<List<String>?> wineIds(String query);
  Future<List<String>?> userIds(String query);

  /// Un résultat de la recherche [query] vient d'être ouvert : évènement de clic pour le tableau de bord
  /// Analytics d'Algolia (taux de clics, CDC p.20). Sans effet si les évènements sont coupés, si [query]
  /// n'est plus la dernière recherche de [index] ou si [objectId] n'en faisait pas partie. Ne lève jamais.
  Future<void> clicked({required String index, required String query, required String objectId});
}

/// Repli : aucune clé configurée.
class NoSearchGateway implements SearchGateway {
  const NoSearchGateway();

  @override
  Future<List<String>?> establishmentIds(String query) async => null;

  @override
  Future<List<String>?> wineIds(String query) async => null;

  @override
  Future<List<String>?> userIds(String query) async => null;

  @override
  Future<void> clicked({required String index, required String query, required String objectId}) async {}
}

/// Envoi HTTP injectable (les tests ne font aucun appel réseau) : renvoie le corps de la réponse,
/// lève sur tout échec, statut non 2xx compris.
typedef SearchTransport = Future<String> Function(Uri url, Map<String, String> headers, String body);

/// API de recherche REST d'Algolia par `dart:io` : pas de nouveau paquet. Clé de recherche seulement
/// (« Search-Only API Key »), jamais la clé d'administration.
/// Un seul hôte (`-dsn`), une tentative par requête : en cas d'échec, la recherche se replie sur le
/// moteur local.
class AlgoliaSearchGateway implements SearchGateway {
  final String appId, apiKey;
  /// Évènements de clic : coupés par défaut (`--dart-define=ANALYTICS_ENABLED=true` pour les activer, comme
  /// Firebase Analytics). Actifs, la recherche demande `clickAnalytics`.
  final bool clickAnalytics;
  /// Étiquettes `analyticsTags` des recherches (client, plateforme) : segmentent le tableau de bord Algolia.
  final List<String> analyticsTags;
  final String _userToken;
  final SearchTransport _post;
  final Duration _timeout;
  final DateTime Function() _now;
  // Cache mémoire de la session, par (index, requête normalisée) ; mis à jour par expiration
  // (kSearchCacheTtl) et borné (kSearchCacheMax), le plus ancien sort en premier.
  final Map<String, ({DateTime at, List<String> ids, String? queryId})> _cache = {};
  // Dernière réponse par index : ce que l'écran affiche, donc ce sur quoi un clic peut être rapporté.
  final Map<String, ({String query, List<String> ids, String? queryId})> _last = {};

  AlgoliaSearchGateway({
    required this.appId,
    required this.apiKey,
    SearchTransport? transport,
    Duration timeout = kSearchTimeout,
    DateTime Function()? clock,
    this.clickAnalytics = false,
    this.analyticsTags = const [],
    String? userToken,
  })  : _post = transport ?? dartIoPost,
        _timeout = timeout,
        _now = clock ?? DateTime.now,
        // Jeton aléatoire par lancement, jamais un identifiant de compte : les « utilisateurs uniques »
        // d'Algolia correspondent aux sessions.
        _userToken = userToken ?? _randomToken();

  @override
  Future<List<String>?> establishmentIds(String query) => _ids(kEstablishmentsIndex, query);

  @override
  Future<List<String>?> wineIds(String query) => _ids(kWinesIndex, query);

  @override
  Future<List<String>?> userIds(String query) => _ids(kUsersIndex, query);

  static String _normalize(String query) => query.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String _randomToken() {
    final random = Random.secure();
    return 'wsapp-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<List<String>?> _ids(String index, String query) async {
    final q = query.trim();
    if (q.length < kSearchMinChars) return null;
    final normalized = _normalize(q);
    final key = '$index|$normalized';
    final cached = _cache[key];
    if (cached != null && _now().difference(cached.at) < kSearchCacheTtl) {
      _last[index] = (query: normalized, ids: cached.ids, queryId: cached.queryId);
      return cached.ids;
    }
    try {
      final body = await _post(
        // L'hôte se termine toujours par `-dsn.algolia.net` : `appId` ne peut pas rediriger ailleurs.
        Uri(scheme: 'https', host: '$appId-dsn.algolia.net', path: '/1/indexes/$index/query'),
        {'X-Algolia-Application-Id': appId, 'X-Algolia-API-Key': apiKey, 'Content-Type': 'application/json'},
        jsonEncode({
          'query': q,
          'hitsPerPage': kSearchMaxHits,
          'attributesToRetrieve': <String>[],
          'attributesToHighlight': <String>[],
          'attributesToSnippet': <String>[],
          if (analyticsTags.isNotEmpty) 'analyticsTags': analyticsTags,
          if (clickAnalytics) 'clickAnalytics': true,
        }),
      ).timeout(_timeout);
      final parsed = _parse(body);
      if (parsed == null) return null;
      _remember(key, parsed.ids, parsed.queryId);
      _last[index] = (query: normalized, ids: parsed.ids, queryId: parsed.queryId);
      return parsed.ids;
    } catch (e) {
      debugPrint('recherche Algolia indisponible ($index): $e');
      return null;
    }
  }

  /// La réponse est une donnée non fiable : seuls les `objectID` texte sains sont gardés, 100 au plus, et
  /// l'identifiant de requête seulement s'il a le format d'Algolia.
  ({List<String> ids, String? queryId})? _parse(String body) {
    final json = jsonDecode(body);
    final hits = json is Map ? json['hits'] : null;
    if (hits is! List) return null;
    final ids = List<String>.unmodifiable([
      for (final hit in hits)
        if (hit is Map)
          if (hit['objectID'] case final String id when id.isNotEmpty && !id.contains('/')) id,
    ].take(kSearchMaxHits));
    final queryId = json['queryID'];
    return (ids: ids, queryId: queryId is String && _queryIdPattern.hasMatch(queryId) ? queryId : null);
  }

  void _remember(String key, List<String> ids, String? queryId) {
    _cache.remove(key);
    if (_cache.length >= kSearchCacheMax) _cache.remove(_cache.keys.first);
    _cache[key] = (at: _now(), ids: ids, queryId: queryId);
  }

  @override
  Future<void> clicked({required String index, required String query, required String objectId}) async {
    if (!clickAnalytics) return;
    final last = _last[index];
    if (last == null || last.queryId == null || last.query != _normalize(query)) return;
    // Position dans l'ordre d'Algolia (1-based), pas dans l'ordre affiché : l'Explorer retrie et filtre
    // lui-même ; le « rang moyen de clic » du tableau de bord suit donc l'ordre d'Algolia.
    final position = last.ids.indexOf(objectId) + 1;
    if (position < 1) return;
    try {
      await _post(
        Uri(scheme: 'https', host: kInsightsHost, path: '/1/events'),
        {'X-Algolia-Application-Id': appId, 'X-Algolia-API-Key': apiKey, 'Content-Type': 'application/json'},
        jsonEncode({
          'events': [
            {
              'eventType': 'click',
              'eventName': 'Search Result Clicked',
              'index': index,
              'userToken': _userToken,
              'queryID': last.queryId,
              'objectIDs': [objectId],
              'positions': [position],
            },
          ],
        }),
      ).timeout(_timeout);
    } catch (e) {
      debugPrint('évènement de clic Algolia non envoyé ($index): $e');
    }
  }
}

/// [SearchTransport] de `dart:io`. Les délais et la taille de la réponse sont bornés.
Future<String> dartIoPost(Uri url, Map<String, String> headers, String body) async {
  final client = HttpClient()..connectionTimeout = kSearchTimeout;
  try {
    final request = await client.postUrl(url);
    for (final h in headers.entries) {
      request.headers.set(h.key, h.value);
    }
    final payload = utf8.encode(body);
    request.contentLength = payload.length; // pas de transfert « chunked » : un corps simple, comme curl
    request.add(payload);
    final response = await request.close().timeout(kSearchTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.timeout(kSearchTimeout)) {
      bytes.add(chunk);
      if (bytes.length > kSearchMaxResponseBytes) throw const FormatException('réponse de recherche trop volumineuse');
    }
    return utf8.decode(bytes.takeBytes());
  } finally {
    client.close(force: true);
  }
}
