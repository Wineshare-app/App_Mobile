import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart';

import 'address_locator.dart';

/// Une suggestion d'adresse : le [label] complet à écrire dans le champ, et ce qu'elle porte (position, commune, code
/// postal, région), prêt à partir en base sans passer par le géocodeur de la plateforme.
@immutable
class AddressSuggestion {
  const AddressSuggestion({required this.label, required this.located});

  final String label;
  final LocatedAddress located;
}

/// Un appel GET : le corps de la réponse, ou une exception (réseau, délai, HTTP non 200, réponse trop grosse).
typedef SuggestionTransport = Future<String> Function(Uri url);

const kSuggestMinChars = 3;
const kSuggestMaxQueryLength = 200;
const kSuggestMaxResults = 5;
const kSuggestTimeout = Duration(seconds: 4);
const kSuggestMaxResponseBytes = 256 * 1024;

/// Suggestions d'adresses de l'API Adresse de la Géoplateforme (IGN) : sans clé, sans compte, France et territoires.
/// Une seule requête rend le libellé, la position, le code postal, la commune et le contexte (département, région).
/// **Ne lève jamais** : sous [kSuggestMinChars] caractères, ou à la moindre panne (réseau, délai, HTTP non 200, réponse
/// illisible), aucune suggestion, et le champ reste une saisie libre que l'enregistrement sait géocoder.
/// Le fournisseur de suggestions est isolé dans cette classe : en changer ne touche qu'elle.
class AddressSuggester {
  const AddressSuggester({SuggestionTransport transport = dartIoGet}) : _transport = transport;

  final SuggestionTransport _transport;

  Future<List<AddressSuggestion>> suggest(String query) async {
    var text = query.trim();
    if (text.length < kSuggestMinChars) return const [];
    if (text.length > kSuggestMaxQueryLength) text = text.substring(0, kSuggestMaxQueryLength);
    try {
      final url = Uri.https('data.geopf.fr', '/geocodage/search/', {'q': text, 'autocomplete': '1', 'limit': '$kSuggestMaxResults'});
      return _parse(await _transport(url));
    } catch (e) {
      // Ce que le professionnel a tapé n'est pas journalisé (le message d'une `HttpException` porte l'URL, donc la requête) :
      // seul le type de l'erreur l'est.
      debugPrint('suggestions d\'adresse indisponibles: ${e.runtimeType}');
      return const [];
    }
  }
}

List<AddressSuggestion> _parse(String body) {
  final json = jsonDecode(body);
  final features = json is Map ? json['features'] : null;
  if (features is! List) return const [];
  final found = <AddressSuggestion>[];
  for (final feature in features) {
    final suggestion = _suggestionOf(feature);
    if (suggestion != null) found.add(suggestion);
    if (found.length == kSuggestMaxResults) break;
  }
  return found;
}

/// Une entité GeoJSON de l'API (coordonnées dans l'ordre [longitude, latitude]), ou `null` si elle est inexploitable :
/// libellé absent, position absente, non numérique ou hors bornes. Jamais d'exception.
AddressSuggestion? _suggestionOf(Object? feature) {
  if (feature is! Map) return null;
  final properties = feature['properties'];
  final geometry = feature['geometry'];
  if (properties is! Map || geometry is! Map) return null;
  final label = _text(properties['label']);
  final coordinates = geometry['coordinates'];
  if (label == null || coordinates is! List || coordinates.length < 2 || coordinates[0] is! num || coordinates[1] is! num) return null;
  final position = validPosition((coordinates[1] as num).toDouble(), (coordinates[0] as num).toDouble());
  if (position == null) return null;
  final postalCode = _text(properties['postcode']);
  // « 75, Paris, Île-de-France » ou « 974, La Réunion » : le code, puis le département, puis la région (le dernier segment).
  // Un contexte d'un seul segment n'est qu'un code : ni département ni région.
  final context = properties['context'];
  final parts = context is String ? context.split(',') : const <String>[];
  return AddressSuggestion(
    label: label,
    located: LocatedAddress(
      lat: position.lat,
      lng: position.lng,
      city: cityLabel(_text(properties['city']), postalCode),
      postalCode: postalCode,
      region: parts.length > 1 ? _text(parts.last) : null,
      department: parts.length > 1 ? _text(parts[1]) : null,
      country: countryName,
    ),
  );
}

/// La chaîne rognée, ou `null` si ce n'est pas une chaîne ou si elle est vide : jamais de chaîne vide en base.
String? _text(Object? value) {
  final t = value is String ? value.trim() : null;
  return t == null || t.isEmpty ? null : t;
}

/// [SuggestionTransport] de `dart:io`. Les délais et la taille de la réponse sont bornés.
Future<String> dartIoGet(Uri url) async {
  final client = HttpClient()..connectionTimeout = kSuggestTimeout;
  try {
    final request = await client.getUrl(url);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(kSuggestTimeout);
    if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}', uri: url);
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.timeout(kSuggestTimeout)) {
      bytes.add(chunk);
      if (bytes.length > kSuggestMaxResponseBytes) throw const FormatException('réponse de suggestions trop volumineuse');
    }
    return utf8.decode(bytes.takeBytes());
  } finally {
    client.close(force: true);
  }
}
