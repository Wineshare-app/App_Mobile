// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EventModel _$EventModelFromJson(Map<String, dynamic> json) => _EventModel(
  id: json['id'] as String,
  title: json['title'] as String,
  category:
      json['category'] == null
          ? EventCategory.unknown
          : _categoryFromJson(json['category']),
  establishmentId: json['establishmentId'] as String? ?? '',
  establishmentName: json['establishmentName'] as String? ?? '',
  city: json['city'] as String? ?? '',
  address: json['address'] as String? ?? '',
  startAt: const TimestampConverter().fromJson(json['startAt']),
  endAt: const TimestampConverter().fromJson(json['endAt']),
  capacity: json['capacity'] == null ? 0 : asInt(json['capacity']),
  registeredCount:
      json['registeredCount'] == null ? 0 : asInt(json['registeredCount']),
  partner: json['partner'] as bool? ?? false,
  vipCost: json['vipCost'] == null ? 0 : asInt(json['vipCost']),
  free: json['free'] as bool? ?? false,
  paidOnSite: json['paidOnSite'] as bool?,
  onSitePrice: (json['onSitePrice'] as num?)?.toDouble(),
  description: json['description'] as String? ?? '',
  image: json['image'] as String?,
  registrationUrl: _registrationUrlFromJson(json['registrationUrl']),
);

Map<String, dynamic> _$EventModelToJson(_EventModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'category': _categoryToJson(instance.category),
      'establishmentId': instance.establishmentId,
      'establishmentName': instance.establishmentName,
      'city': instance.city,
      'address': instance.address,
      'startAt': const TimestampConverter().toJson(instance.startAt),
      'endAt': const TimestampConverter().toJson(instance.endAt),
      'capacity': instance.capacity,
      'registeredCount': instance.registeredCount,
      'partner': instance.partner,
      'vipCost': instance.vipCost,
      'free': instance.free,
      'paidOnSite': instance.paidOnSite,
      'onSitePrice': instance.onSitePrice,
      'description': instance.description,
      'image': instance.image,
      'registrationUrl': instance.registrationUrl,
    };
