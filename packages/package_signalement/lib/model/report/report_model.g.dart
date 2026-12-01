// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ReportModelImpl _$$ReportModelImplFromJson(Map<String, dynamic> json) =>
    _$ReportModelImpl(
      fromId: const DocumentReferenceJsonConverter().fromJson(json['fromId']),
      objectReported: const DocumentReferenceJsonConverter()
          .fromJson(json['objectReported']),
      type: $enumDecodeNullable(_$SignalementTypeEnumMap, json['type']),
      sendAt: const TimestampConverter().fromJson(json['sendAt']),
      categories: (json['categories'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      description: json['description'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$$ReportModelImplToJson(_$ReportModelImpl instance) =>
    <String, dynamic>{
      'fromId': const DocumentReferenceJsonConverter().toJson(instance.fromId),
      'objectReported': const DocumentReferenceJsonConverter()
          .toJson(instance.objectReported),
      'type': _$SignalementTypeEnumMap[instance.type],
      'sendAt': const TimestampConverter().toJson(instance.sendAt),
      'categories': instance.categories,
      'description': instance.description,
      'metadata': instance.metadata,
    };

const _$SignalementTypeEnumMap = {
  SignalementType.cancellation: 'cancellation',
  SignalementType.report: 'report',
  SignalementType.other: 'other',
};
