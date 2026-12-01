import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'post_model.dart';

part 'establishment_model.freezed.dart';
part 'establishment_model.g.dart';

/// Flatten `location{lat,lng}` from seed layout to `lat` field.
Object? _readLat(Map json, String key) => (json['location'] is Map ? (json['location'] as Map)['lat'] : json['lat']);

/// Flatten `location{lat,lng}` from seed layout to `lng` field.
Object? _readLng(Map json, String key) => (json['location'] is Map ? (json['location'] as Map)['lng'] : json['lng']);

/// Catalogue figé des tags d'établissement (validé user 2026-09-22). L'app pro n'en propose pas d'autres :
/// libellés identiques partout, et le CDC (p.9/p.14) laisse la liste « à définir ».
const List<String> kEstablishmentTags = [
  // Ambiance
  'Tranquille', 'Convivial', 'Cave voûtée', 'Musique live',
  // Espace et accès
  'Terrasse', 'Accessible PMR',
  // Restauration
  'Petite restauration', 'Restauration complète',
  // Offre vins
  'Vins nature', 'Vins bio', 'Vins au verre', 'Vente à emporter',
  // Services
  'Dégustation', 'Privatisation', 'Réservation conseillée', 'Animaux acceptés',
];

/// Nombre dessiné sur la fiche (2 lignes de 2) ; au moins 1 est obligatoire (astérisque de p-093).
const int kMaxEstablishmentTags = 4;

/// establishments/{id} — champs lus par le client (seed : name, type, city, address, location{lat,lng},
/// tags[], description, openUntil, contactEmail, contactPhone, images[], partner, rating, reviewsCount).
/// `location{lat,lng}` du seed est aplati en `lat`/`lng` via readValue hooks (jamais réécrit par le client).
/// Les champs éditoriaux (type, tags, description, openUntil, contact*) seront alimentés par l'app pro ;
/// tous ont une valeur par défaut, la fiche se dégrade proprement quand ils manquent.
@freezed
abstract class EstablishmentModel with _$EstablishmentModel {
  const factory EstablishmentModel({
    required String id,
    required String name,
    /// uid du professionnel propriétaire (écrit une seule fois à la création). `null` sur les docs seedés.
    String? ownerUid,
    @Default('') String type,
    @Default('') String city,
    @Default('') String address,
    @Default('') String postalCode,
    @Default('') String region,
    /// Nom du département (« Paris », « Rhône »), écrit avec `region` par l'app pro à partir de l'adresse localisée ; sert
    /// à la recherche par département. Le code se retrouve dans `postalCode`.
    @Default('') String department,
    /// Pays (« France » : l'app ne couvre que la France et ses territoires), écrit comme `department`.
    @Default('') String country,
    @JsonKey(readValue: _readLat) double? lat,
    @JsonKey(readValue: _readLng) double? lng,
    @Default([]) List<String> tags,
    @Default('') String description,
    /// Heure de fermeture brute du seed (« 22h ») — le libellé « Ouvert jusqu'à 22h » est côté UI.
    @Default('') String openUntil,
    String? contactEmail,
    String? contactPhone,
    @Default([]) List<String> images,
    String? logoUrl,
    /// Publication de la fiche côté client ; une fiche neuve reste privée tant que le pro ne la publie pas.
    @Default(false) bool visible,
    /// Nom minuscule/sans accent, pour une recherche par préfixe (écrit par le pro, jamais affiché).
    @Default('') String nameNormalized,
    /// mon..sun bruts. Le modèle typé `OpeningHours` arrive en incrément E ; d'ici là aucun converter,
    /// donc aucun document ne peut devenir illisible à cause d'un horaire mal formé.
    @Default({}) Map<String, dynamic> openingHours,
    @Default(false) bool partner,
    /// Abonnement Premium actif : écrit par le serveur (webhook RevenueCat), jamais par un client (règles Firestore).
    @Default(false) bool premium,
    /// Établissement fondateur (formule Fondateur, 50 premières places) : posé par le serveur (webhook RevenueCat) à l'achat, à vie ; jamais écrit par un client (règles Firestore).
    @Default(false) bool founder,
    @Default(0) double rating,
    @JsonKey(fromJson: asInt) @Default(0) int reviewsCount,
  }) = _EstablishmentModel;
  const EstablishmentModel._();

  factory EstablishmentModel.fromJson(Map<String, dynamic> json) => _$EstablishmentModelFromJson(json);
  factory EstablishmentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => EstablishmentModel.fromJson({...doc.data()!, 'id': doc.id});

  String? get thumbnailUrl => images.isEmpty ? null : images.first;
  bool get hasContact => (contactEmail?.isNotEmpty ?? false) || (contactPhone?.isNotEmpty ?? false);
  /// Snapshot stocké dans posts/{id}.establishment (layout feed §2).
  PostEstablishment toPostSnapshot() => PostEstablishment(id: id, name: name, city: city, lat: lat, lng: lng);
}
