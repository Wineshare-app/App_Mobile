// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wine_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WineModel _$WineModelFromJson(Map<String, dynamic> json) => _WineModel(
  id: json['id'] as String,
  name: json['name'] as String,
  region: json['region'] as String? ?? '',
  appellation: json['appellation'] as String? ?? '',
  country: json['country'] as String? ?? '',
  color: json['color'] as String? ?? '',
  bottlePrice: (json['bottlePrice'] as num?)?.toDouble(),
  glassPrice: (json['glassPrice'] as num?)?.toDouble(),
  image: json['image'] as String?,
  establishmentIds:
      (json['establishmentIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
);

Map<String, dynamic> _$WineModelToJson(_WineModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'region': instance.region,
      'appellation': instance.appellation,
      'country': instance.country,
      'color': instance.color,
      'bottlePrice': instance.bottlePrice,
      'glassPrice': instance.glassPrice,
      'image': instance.image,
      'establishmentIds': instance.establishmentIds,
    };
