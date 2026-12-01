import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'wine_model.freezed.dart';
part 'wine_model.g.dart';

/// wines/{id} — champs lus par le client (seed : name, region, appellation, country, color,
/// bottlePrice, glassPrice, image, establishmentIds[]).
/// Les prix sont saisis par l'établissement (app pro) : `null` = non communiqué, pas 0.
@freezed
abstract class WineModel with _$WineModel {
  const factory WineModel({
    required String id,
    required String name,
    @Default('') String region,
    @Default('') String appellation,
    @Default('') String country,
    /// « rouge », « blanc », « rose », « petillant » — libre côté seed.
    @Default('') String color,
    double? bottlePrice,
    double? glassPrice,
    String? image,
    @Default([]) List<String> establishmentIds,
  }) = _WineModel;
  const WineModel._();
  factory WineModel.fromJson(Map<String, dynamic> json) => _$WineModelFromJson(json);

  /// « Bordeaux, France · Margaux AOC » — sous-titre de la carte des vins.
  String get origin => [region, appellation].where((e) => e.isNotEmpty).join(' · ');
  factory WineModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => WineModel.fromJson({...doc.data()!, 'id': doc.id});
}
