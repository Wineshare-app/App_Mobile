// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'establishment_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EstablishmentModel _$EstablishmentModelFromJson(
  Map<String, dynamic> json,
) => _EstablishmentModel(
  id: json['id'] as String,
  name: json['name'] as String,
  ownerUid: json['ownerUid'] as String?,
  type: json['type'] as String? ?? '',
  city: json['city'] as String? ?? '',
  address: json['address'] as String? ?? '',
  postalCode: json['postalCode'] as String? ?? '',
  region: json['region'] as String? ?? '',
  department: json['department'] as String? ?? '',
  country: json['country'] as String? ?? '',
  lat: (_readLat(json, 'lat') as num?)?.toDouble(),
  lng: (_readLng(json, 'lng') as num?)?.toDouble(),
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  description: json['description'] as String? ?? '',
  openUntil: json['openUntil'] as String? ?? '',
  contactEmail: json['contactEmail'] as String?,
  contactPhone: json['contactPhone'] as String?,
  images:
      (json['images'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  logoUrl: json['logoUrl'] as String?,
  visible: json['visible'] as bool? ?? false,
  nameNormalized: json['nameNormalized'] as String? ?? '',
  openingHours: json['openingHours'] as Map<String, dynamic>? ?? const {},
  partner: json['partner'] as bool? ?? false,
  premium: json['premium'] as bool? ?? false,
  founder: json['founder'] as bool? ?? false,
  rating: (json['rating'] as num?)?.toDouble() ?? 0,
  reviewsCount: json['reviewsCount'] == null ? 0 : asInt(json['reviewsCount']),
);

Map<String, dynamic> _$EstablishmentModelToJson(_EstablishmentModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'ownerUid': instance.ownerUid,
      'type': instance.type,
      'city': instance.city,
      'address': instance.address,
      'postalCode': instance.postalCode,
      'region': instance.region,
      'department': instance.department,
      'country': instance.country,
      'lat': instance.lat,
      'lng': instance.lng,
      'tags': instance.tags,
      'description': instance.description,
      'openUntil': instance.openUntil,
      'contactEmail': instance.contactEmail,
      'contactPhone': instance.contactPhone,
      'images': instance.images,
      'logoUrl': instance.logoUrl,
      'visible': instance.visible,
      'nameNormalized': instance.nameNormalized,
      'openingHours': instance.openingHours,
      'partner': instance.partner,
      'premium': instance.premium,
      'founder': instance.founder,
      'rating': instance.rating,
      'reviewsCount': instance.reviewsCount,
    };
