import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:package_signalement/package_signalement.dart';

part 'report_model.freezed.dart';
part 'report_model.g.dart';

/// {@category Model}
/// {@category Report}
/// 
/// Contient toutes les données d'un signalement.
@freezed
class ReportModel with _$ReportModel {
  const factory ReportModel({
    @DocumentReferenceJsonConverter() final DocumentReference? fromId,
    @DocumentReferenceJsonConverter() final DocumentReference? objectReported,
    final SignalementType? type,
    @TimestampConverter() final DateTime? sendAt,
    final List<String>? categories,
    final String? description,
    final Map<String, dynamic>? metadata,
  }) = _ReportModel;

  factory ReportModel.fromJson(Map<String, dynamic> json) => _$ReportModelFromJson(json);
}