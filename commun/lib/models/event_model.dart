import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'post_model.dart';

part 'event_model.freezed.dart';
part 'event_model.g.dart';

/// Catégories de la maquette (chips « Dégustation / Atelier / Soirée / Salon »).
/// `unknown` absorbe toute valeur inattendue du seed plutôt que de faire échouer la lecture.
enum EventCategory {
  degustation,
  atelier,
  soiree,
  salon,
  unknown;

  static EventCategory parse(Object? v) =>
      EventCategory.values.firstWhere((c) => c.name == v, orElse: () => EventCategory.unknown);
}

EventCategory _categoryFromJson(Object? v) => EventCategory.parse(v);
String _categoryToJson(EventCategory c) => c.name;

/// Lien d'inscription externe : https, nom d'hôte, 500 caractères au plus ; sinon null. Seule validation, partagée par les deux apps.
Uri? parseRegistrationUri(String? url) {
  final uri = url == null || !url.startsWith('https://') || url.length > 500 || url.contains(RegExp(r'\s')) ? null : Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty ? uri : null;
}

/// Un autre type que texte en base ne doit pas faire disparaître l'évènement des listes.
String? _registrationUrlFromJson(Object? v) => v is String ? v : null;

/// events/{id} — seed : title, category, establishmentId/Name, city, address, startAt, endAt,
/// capacity, registeredCount, partner, vipCost, free, paidOnSite, onSitePrice, description, image, registrationUrl.
@freezed
abstract class EventModel with _$EventModel {
  const factory EventModel({
    required String id,
    required String title,
    @JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson) @Default(EventCategory.unknown) EventCategory category,
    @Default('') String establishmentId,
    @Default('') String establishmentName,
    @Default('') String city,
    @Default('') String address,
    @TimestampConverter() DateTime? startAt,
    @TimestampConverter() DateTime? endAt,
    @JsonKey(fromJson: asInt) @Default(0) int capacity,
    @JsonKey(fromJson: asInt) @Default(0) int registeredCount,
    @Default(false) bool partner,
    /// Coût en points VIP ; 0 quand l'événement est gratuit.
    @JsonKey(fromJson: asInt) @Default(0) int vipCost,
    @Default(false) bool free,
    /// Payant sur place (R08), distinct des points VIP ; null = non renseigné.
    bool? paidOnSite,
    /// Prix sur place en euros TTC, seulement si `paidOnSite`.
    double? onSitePrice,
    @Default('') String description,
    String? image,
    /// Lien externe vers la page d'inscription, facultatif ; voir `registrationUri`.
    @JsonKey(fromJson: _registrationUrlFromJson) String? registrationUrl,
  }) = _EventModel;
  const EventModel._();

  factory EventModel.fromJson(Map<String, dynamic> json) => _$EventModelFromJson(json);
  factory EventModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => EventModel.fromJson({...doc.data()!, 'id': doc.id});

  /// « 8 places restantes » ; jamais négatif même si le compteur dérape.
  int get seatsLeft => (capacity - registeredCount).clamp(0, capacity);
  bool get isFull => seatsLeft == 0;
  /// Coûte des points : `free` fait foi, `vipCost` n'est qu'un montant.
  bool get costsPoints => !free && vipCost > 0;
  /// « Le Barav, 6 rue Dupuis, Paris 3e » — lieu complet de la fiche.
  String get venue => [establishmentName, address].where((e) => e.isNotEmpty).join(', ');
  /// « Le Barav, Paris 3e » — lieu court de la carte et des lignes de réservation.
  String get venueShort => [establishmentName, city].where((e) => e.isNotEmpty).join(', ');

  /// Le lien d'inscription seulement s'il est valide (https, hôte, longueur).
  Uri? get registrationUri => parseRegistrationUri(registrationUrl);

  bool isPast(DateTime now) => (endAt ?? startAt)?.isBefore(now) ?? false;
}
