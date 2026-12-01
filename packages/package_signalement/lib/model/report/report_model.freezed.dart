// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'report_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

ReportModel _$ReportModelFromJson(Map<String, dynamic> json) {
  return _ReportModel.fromJson(json);
}

/// @nodoc
mixin _$ReportModel {
  @DocumentReferenceJsonConverter()
  DocumentReference<Object?>? get fromId => throw _privateConstructorUsedError;
  @DocumentReferenceJsonConverter()
  DocumentReference<Object?>? get objectReported =>
      throw _privateConstructorUsedError;
  SignalementType? get type => throw _privateConstructorUsedError;
  @TimestampConverter()
  DateTime? get sendAt => throw _privateConstructorUsedError;
  List<String>? get categories => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  Map<String, dynamic>? get metadata => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ReportModelCopyWith<ReportModel> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ReportModelCopyWith<$Res> {
  factory $ReportModelCopyWith(
          ReportModel value, $Res Function(ReportModel) then) =
      _$ReportModelCopyWithImpl<$Res, ReportModel>;
  @useResult
  $Res call(
      {@DocumentReferenceJsonConverter() DocumentReference<Object?>? fromId,
      @DocumentReferenceJsonConverter()
      DocumentReference<Object?>? objectReported,
      SignalementType? type,
      @TimestampConverter() DateTime? sendAt,
      List<String>? categories,
      String? description,
      Map<String, dynamic>? metadata});
}

/// @nodoc
class _$ReportModelCopyWithImpl<$Res, $Val extends ReportModel>
    implements $ReportModelCopyWith<$Res> {
  _$ReportModelCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? fromId = freezed,
    Object? objectReported = freezed,
    Object? type = freezed,
    Object? sendAt = freezed,
    Object? categories = freezed,
    Object? description = freezed,
    Object? metadata = freezed,
  }) {
    return _then(_value.copyWith(
      fromId: freezed == fromId
          ? _value.fromId
          : fromId // ignore: cast_nullable_to_non_nullable
              as DocumentReference<Object?>?,
      objectReported: freezed == objectReported
          ? _value.objectReported
          : objectReported // ignore: cast_nullable_to_non_nullable
              as DocumentReference<Object?>?,
      type: freezed == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as SignalementType?,
      sendAt: freezed == sendAt
          ? _value.sendAt
          : sendAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      categories: freezed == categories
          ? _value.categories
          : categories // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      metadata: freezed == metadata
          ? _value.metadata
          : metadata // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ReportModelImplCopyWith<$Res>
    implements $ReportModelCopyWith<$Res> {
  factory _$$ReportModelImplCopyWith(
          _$ReportModelImpl value, $Res Function(_$ReportModelImpl) then) =
      __$$ReportModelImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@DocumentReferenceJsonConverter() DocumentReference<Object?>? fromId,
      @DocumentReferenceJsonConverter()
      DocumentReference<Object?>? objectReported,
      SignalementType? type,
      @TimestampConverter() DateTime? sendAt,
      List<String>? categories,
      String? description,
      Map<String, dynamic>? metadata});
}

/// @nodoc
class __$$ReportModelImplCopyWithImpl<$Res>
    extends _$ReportModelCopyWithImpl<$Res, _$ReportModelImpl>
    implements _$$ReportModelImplCopyWith<$Res> {
  __$$ReportModelImplCopyWithImpl(
      _$ReportModelImpl _value, $Res Function(_$ReportModelImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? fromId = freezed,
    Object? objectReported = freezed,
    Object? type = freezed,
    Object? sendAt = freezed,
    Object? categories = freezed,
    Object? description = freezed,
    Object? metadata = freezed,
  }) {
    return _then(_$ReportModelImpl(
      fromId: freezed == fromId
          ? _value.fromId
          : fromId // ignore: cast_nullable_to_non_nullable
              as DocumentReference<Object?>?,
      objectReported: freezed == objectReported
          ? _value.objectReported
          : objectReported // ignore: cast_nullable_to_non_nullable
              as DocumentReference<Object?>?,
      type: freezed == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as SignalementType?,
      sendAt: freezed == sendAt
          ? _value.sendAt
          : sendAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      categories: freezed == categories
          ? _value._categories
          : categories // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      metadata: freezed == metadata
          ? _value._metadata
          : metadata // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ReportModelImpl implements _ReportModel {
  const _$ReportModelImpl(
      {@DocumentReferenceJsonConverter() this.fromId,
      @DocumentReferenceJsonConverter() this.objectReported,
      this.type,
      @TimestampConverter() this.sendAt,
      final List<String>? categories,
      this.description,
      final Map<String, dynamic>? metadata})
      : _categories = categories,
        _metadata = metadata;

  factory _$ReportModelImpl.fromJson(Map<String, dynamic> json) =>
      _$$ReportModelImplFromJson(json);

  @override
  @DocumentReferenceJsonConverter()
  final DocumentReference<Object?>? fromId;
  @override
  @DocumentReferenceJsonConverter()
  final DocumentReference<Object?>? objectReported;
  @override
  final SignalementType? type;
  @override
  @TimestampConverter()
  final DateTime? sendAt;
  final List<String>? _categories;
  @override
  List<String>? get categories {
    final value = _categories;
    if (value == null) return null;
    if (_categories is EqualUnmodifiableListView) return _categories;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final String? description;
  final Map<String, dynamic>? _metadata;
  @override
  Map<String, dynamic>? get metadata {
    final value = _metadata;
    if (value == null) return null;
    if (_metadata is EqualUnmodifiableMapView) return _metadata;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'ReportModel(fromId: $fromId, objectReported: $objectReported, type: $type, sendAt: $sendAt, categories: $categories, description: $description, metadata: $metadata)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ReportModelImpl &&
            (identical(other.fromId, fromId) || other.fromId == fromId) &&
            (identical(other.objectReported, objectReported) ||
                other.objectReported == objectReported) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.sendAt, sendAt) || other.sendAt == sendAt) &&
            const DeepCollectionEquality()
                .equals(other._categories, _categories) &&
            (identical(other.description, description) ||
                other.description == description) &&
            const DeepCollectionEquality().equals(other._metadata, _metadata));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      fromId,
      objectReported,
      type,
      sendAt,
      const DeepCollectionEquality().hash(_categories),
      description,
      const DeepCollectionEquality().hash(_metadata));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ReportModelImplCopyWith<_$ReportModelImpl> get copyWith =>
      __$$ReportModelImplCopyWithImpl<_$ReportModelImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ReportModelImplToJson(
      this,
    );
  }
}

abstract class _ReportModel implements ReportModel {
  const factory _ReportModel(
      {@DocumentReferenceJsonConverter()
      final DocumentReference<Object?>? fromId,
      @DocumentReferenceJsonConverter()
      final DocumentReference<Object?>? objectReported,
      final SignalementType? type,
      @TimestampConverter() final DateTime? sendAt,
      final List<String>? categories,
      final String? description,
      final Map<String, dynamic>? metadata}) = _$ReportModelImpl;

  factory _ReportModel.fromJson(Map<String, dynamic> json) =
      _$ReportModelImpl.fromJson;

  @override
  @DocumentReferenceJsonConverter()
  DocumentReference<Object?>? get fromId;
  @override
  @DocumentReferenceJsonConverter()
  DocumentReference<Object?>? get objectReported;
  @override
  SignalementType? get type;
  @override
  @TimestampConverter()
  DateTime? get sendAt;
  @override
  List<String>? get categories;
  @override
  String? get description;
  @override
  Map<String, dynamic>? get metadata;
  @override
  @JsonKey(ignore: true)
  _$$ReportModelImplCopyWith<_$ReportModelImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
