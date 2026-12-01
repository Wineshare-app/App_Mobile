// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'promotion_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PromotionModel _$PromotionModelFromJson(Map<String, dynamic> json) =>
    _PromotionModel(
      id: json['id'] as String,
      title: json['title'] as String,
      badge: json['badge'] as String? ?? '',
      establishmentId: json['establishmentId'] as String? ?? '',
      validityLabel: json['validityLabel'] as String? ?? '',
      description: json['description'] as String? ?? '',
      image: json['image'] as String?,
      minPurchase: (json['minPurchase'] as num?)?.toDouble() ?? 0,
      startAt: const TimestampConverter().fromJson(json['startAt']),
      validUntil: const TimestampConverter().fromJson(json['validUntil']),
    );

Map<String, dynamic> _$PromotionModelToJson(_PromotionModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'badge': instance.badge,
      'establishmentId': instance.establishmentId,
      'validityLabel': instance.validityLabel,
      'description': instance.description,
      'image': instance.image,
      'minPurchase': instance.minPurchase,
      'startAt': const TimestampConverter().toJson(instance.startAt),
      'validUntil': const TimestampConverter().toJson(instance.validUntil),
    };
