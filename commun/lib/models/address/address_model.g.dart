// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AddressModel _$AddressModelFromJson(Map<String, dynamic> json) =>
    _AddressModel(
      streetName: json['streetName'] as String?,
      streetNumber: json['streetNumber'] as String?,
      zipCode: json['zipCode'] as String?,
      city: json['city'] as String?,
      addressLabel: $enumDecodeNullable(
        _$AddressLabelEnumMap,
        json['addressLabel'],
      ),
    );

Map<String, dynamic> _$AddressModelToJson(_AddressModel instance) =>
    <String, dynamic>{
      'streetName': instance.streetName,
      'streetNumber': instance.streetNumber,
      'zipCode': instance.zipCode,
      'city': instance.city,
      'addressLabel': _$AddressLabelEnumMap[instance.addressLabel],
    };

const _$AddressLabelEnumMap = {
  AddressLabel.home: 'home',
  AddressLabel.work: 'work',
  AddressLabel.other: 'other',
};
