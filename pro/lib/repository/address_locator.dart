import 'package:commun/commun.dart' show normalize;
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';

/// Une adresse localisée : sa position, et ce que le géocodage inverse a fourni de la commune. [city] est le libellé
/// de l'interface (« Paris 3e », voir [cityLabel]), pas la commune brute ; [department] est le nom du département
/// (« Rhône », « La Réunion »), [country] le pays. Un champ que la source ne fournit pas est `null`, jamais une chaîne vide.
@immutable
class LocatedAddress {
  const LocatedAddress({required this.lat, required this.lng, this.city, this.postalCode, this.region, this.department, this.country});

  final double lat, lng;
  final String? city, postalCode, region, department, country;
}

/// Couture entre l'app et le géocodeur de la plateforme : tout ce que l'app lui demande passe ici, les tests la
/// remplacent (`addressLocatorProvider`), jamais le vrai géocodeur ni le réseau.
abstract class AddressLocator {
  /// L'adresse localisée de [address], ou `null` si elle n'a pas pu l'être (adresse vide, aucun résultat, hors-ligne,
  /// exception, délai dépassé, valeur non finie ou hors bornes, position hors des pays pris en charge). Ne lève jamais.
  Future<LocatedAddress?> locate(String address);
}

/// La position si elle est exploitable : nombres finis, `lat` dans [-90, 90], `lng` dans [-180, 180] ; sinon `null`.
/// Seule garde avant l'écriture Firestore (le contrôleur la rejoue sur ce que rend n'importe quel [AddressLocator]).
({double lat, double lng})? validPosition(double lat, double lng) =>
    lat.isFinite && lng.isFinite && lat.abs() <= 90 && lng.abs() <= 180 ? (lat: lat, lng: lng) : null;

/// Pays où l'app est exploitée : la France et ses territoires, en codes ISO 3166-1 alpha-2 comme le géocodeur les rend
/// (la Réunion est « RE », pas « FR »). À élargir le jour où l'app s'ouvre à un autre pays.
const supportedCountries = {'FR', 'GP', 'MQ', 'GF', 'RE', 'YT', 'PM', 'BL', 'MF', 'WF', 'PF', 'NC'};

/// Le pays écrit sur toute adresse localisée : [supportedCountries] ne contient que la France et ses territoires, que le
/// géocodeur nomme chacun à sa façon (« RE » pour la Réunion). À remplacer par celui du géocodeur le jour où l'app s'ouvre
/// à un autre pays.
const countryName = 'France';

/// Communes à arrondissements : nom d'affichage, base du code postal (75000 + n) et nombre d'arrondissements.
const _arrondissements = {'paris': ('Paris', 75000, 20), 'lyon': ('Lyon', 69000, 9), 'marseille': ('Marseille', 13000, 16)};

String? _blankToNull(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// Le libellé de ville de l'interface : « Paris 3e », « Lyon 2e », « Marseille 1er » pour ces trois communes, d'après
/// le code postal (Paris 75001-75020 et 75116, qui est le 16e ; Lyon 69001-69009 ; Marseille 13001-13016) ; ailleurs,
/// [locality] rognée telle quelle. `null` si [locality] est absente ou vide. La commune doit correspondre au code
/// postal (sans casse ni accents) : un 69001 sous « Villeurbanne » ne devient pas « Lyon 1er ».
String? cityLabel(String? locality, String? postalCode) {
  final city = _blankToNull(locality);
  if (city == null) return null;
  final code = int.tryParse(postalCode?.trim() ?? '');
  final district = _arrondissements[normalize(city)];
  if (code == null || district == null) return city;
  final (name, base, count) = district;
  final n = name == 'Paris' && code == 75116 ? 16 : code - base;
  return n < 1 || n > count ? city : '$name ${n == 1 ? '1er' : '${n}e'}';
}

/// Appels de plateforme, injectables : le géocodeur réel est impossible en test.
typedef ForwardGeocode = Future<List<Location>> Function(String address);
typedef ReverseGeocode = Future<List<Placemark>> Function(double lat, double lng);

Future<List<Location>> _platformForward(String address) => locationFromAddress(address);
Future<List<Placemark>> _platformReverse(double lat, double lng) => placemarkFromCoordinates(lat, lng);

/// Le vrai géocodeur (CLGeocoder sur iOS, Geocoder sur Android), via `geocoding` : le seul fichier qui touche au package.
/// Premier résultat retenu ; aucune clé, aucune facturation.
///
/// **Le géocodeur d'iOS devine au lieu de refuser** : « xqzjw vkptr 99999 zzzzq » a rendu une position dans le désert de
/// Mojave. Une position n'est donc retenue que si le géocodage inverse la place dans un pays pris en charge
/// ([supportedCountries]) ; vérification impossible = non localisée, jamais écrite à l'aveugle.
/// Une suggestion choisie (`AddressSuggester`) apporte ses propres coordonnées et se passe de ce géocodage.
class GeocodingAddressLocator implements AddressLocator {
  const GeocodingAddressLocator({ForwardGeocode forward = _platformForward, ReverseGeocode reverse = _platformReverse})
      : _forward = forward,
        _reverse = reverse;

  final ForwardGeocode _forward;
  final ReverseGeocode _reverse;

  static const _timeout = Duration(seconds: 8);

  @override
  Future<LocatedAddress?> locate(String address) async {
    final query = address.trim();
    if (query.isEmpty) return null;
    try {
      final found = await _forward(query).timeout(_timeout);
      final position = found.isEmpty ? null : validPosition(found.first.latitude, found.first.longitude);
      if (position == null) {
        // L'adresse saisie n'est pas journalisée : seule la cause de l'échec l'est.
        debugPrint('adresse non localisée: aucun résultat exploitable');
        return null;
      }
      final places = await _reverse(position.lat, position.lng).timeout(_timeout);
      // Le même premier résultat sert au pays et à la commune : aucun appel de plus.
      final place = places.isEmpty ? null : places.first;
      final country = place?.isoCountryCode;
      if (place == null || country == null || !supportedCountries.contains(country.toUpperCase())) {
        debugPrint('adresse non localisée: position hors des pays pris en charge (${country ?? 'pays inconnu'})');
        return null;
      }
      final postalCode = _blankToNull(place.postalCode);
      return LocatedAddress(
        lat: position.lat,
        lng: position.lng,
        city: cityLabel(place.locality, postalCode),
        postalCode: postalCode,
        region: _blankToNull(place.administrativeArea),
        department: _blankToNull(place.subAdministrativeArea),
        country: countryName,
      );
    } catch (e) {
      debugPrint('adresse non localisée: $e');
      return null;
    }
  }
}
