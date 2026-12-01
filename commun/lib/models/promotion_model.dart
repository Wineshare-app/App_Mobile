import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'promotion_model.freezed.dart';
part 'promotion_model.g.dart';

/// promotions/{id} — offre d'un établissement (seed : title, badge, establishmentId, validityLabel, image).
/// Saisie par l'établissement dans l'app pro ; `validityLabel` est le libellé déjà formaté (« Valable jusqu'au 30 juin »).
/// Les promotions écrites par l'app pro portent aussi `minPurchase`, `startAt` et `validUntil` ; les documents du seed
/// n'en ont aucun (0 et `null`).
@freezed
abstract class PromotionModel with _$PromotionModel {
  const PromotionModel._();

  const factory PromotionModel({
    required String id,
    required String title,
    /// Pastille courte affichée à droite de la carte : « -30% », « 2+1 ».
    @Default('') String badge,
    @Default('') String establishmentId,
    @Default('') String validityLabel,
    @Default('') String description,
    String? image,
    /// Seuil d'achat (« à partir de X € ») d'une réduction en montant ; 0 = aucun.
    @Default(0) double minPurchase,
    @TimestampConverter() DateTime? startAt,
    @TimestampConverter() DateTime? validUntil,
  }) = _PromotionModel;
  factory PromotionModel.fromJson(Map<String, dynamic> json) => _$PromotionModelFromJson(json);
  factory PromotionModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => PromotionModel.fromJson({...doc.data()!, 'id': doc.id});

  /// En cours à [t] : commencée (`startAt`, incluse) et pas finie (`validUntil`, incluse). Une date absente ne
  /// borne pas : un document du seed, sans aucune date, est toujours en cours.
  bool isActiveAt(DateTime t) => (startAt == null || !startAt!.isAfter(t)) && (validUntil == null || !validUntil!.isBefore(t));
}
