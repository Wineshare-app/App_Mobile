// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'promotion_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PromotionModel {

 String get id; String get title;/// Pastille courte affichée à droite de la carte : « -30% », « 2+1 ».
 String get badge; String get establishmentId; String get validityLabel; String get description; String? get image;/// Seuil d'achat (« à partir de X € ») d'une réduction en montant ; 0 = aucun.
 double get minPurchase;@TimestampConverter() DateTime? get startAt;@TimestampConverter() DateTime? get validUntil;
/// Create a copy of PromotionModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PromotionModelCopyWith<PromotionModel> get copyWith => _$PromotionModelCopyWithImpl<PromotionModel>(this as PromotionModel, _$identity);

  /// Serializes this PromotionModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PromotionModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.badge, badge) || other.badge == badge)&&(identical(other.establishmentId, establishmentId) || other.establishmentId == establishmentId)&&(identical(other.validityLabel, validityLabel) || other.validityLabel == validityLabel)&&(identical(other.description, description) || other.description == description)&&(identical(other.image, image) || other.image == image)&&(identical(other.minPurchase, minPurchase) || other.minPurchase == minPurchase)&&(identical(other.startAt, startAt) || other.startAt == startAt)&&(identical(other.validUntil, validUntil) || other.validUntil == validUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,badge,establishmentId,validityLabel,description,image,minPurchase,startAt,validUntil);

@override
String toString() {
  return 'PromotionModel(id: $id, title: $title, badge: $badge, establishmentId: $establishmentId, validityLabel: $validityLabel, description: $description, image: $image, minPurchase: $minPurchase, startAt: $startAt, validUntil: $validUntil)';
}


}

/// @nodoc
abstract mixin class $PromotionModelCopyWith<$Res>  {
  factory $PromotionModelCopyWith(PromotionModel value, $Res Function(PromotionModel) _then) = _$PromotionModelCopyWithImpl;
@useResult
$Res call({
 String id, String title, String badge, String establishmentId, String validityLabel, String description, String? image, double minPurchase,@TimestampConverter() DateTime? startAt,@TimestampConverter() DateTime? validUntil
});




}
/// @nodoc
class _$PromotionModelCopyWithImpl<$Res>
    implements $PromotionModelCopyWith<$Res> {
  _$PromotionModelCopyWithImpl(this._self, this._then);

  final PromotionModel _self;
  final $Res Function(PromotionModel) _then;

/// Create a copy of PromotionModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? badge = null,Object? establishmentId = null,Object? validityLabel = null,Object? description = null,Object? image = freezed,Object? minPurchase = null,Object? startAt = freezed,Object? validUntil = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,badge: null == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String,establishmentId: null == establishmentId ? _self.establishmentId : establishmentId // ignore: cast_nullable_to_non_nullable
as String,validityLabel: null == validityLabel ? _self.validityLabel : validityLabel // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,minPurchase: null == minPurchase ? _self.minPurchase : minPurchase // ignore: cast_nullable_to_non_nullable
as double,startAt: freezed == startAt ? _self.startAt : startAt // ignore: cast_nullable_to_non_nullable
as DateTime?,validUntil: freezed == validUntil ? _self.validUntil : validUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PromotionModel].
extension PromotionModelPatterns on PromotionModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PromotionModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PromotionModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PromotionModel value)  $default,){
final _that = this;
switch (_that) {
case _PromotionModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PromotionModel value)?  $default,){
final _that = this;
switch (_that) {
case _PromotionModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String badge,  String establishmentId,  String validityLabel,  String description,  String? image,  double minPurchase, @TimestampConverter()  DateTime? startAt, @TimestampConverter()  DateTime? validUntil)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PromotionModel() when $default != null:
return $default(_that.id,_that.title,_that.badge,_that.establishmentId,_that.validityLabel,_that.description,_that.image,_that.minPurchase,_that.startAt,_that.validUntil);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String badge,  String establishmentId,  String validityLabel,  String description,  String? image,  double minPurchase, @TimestampConverter()  DateTime? startAt, @TimestampConverter()  DateTime? validUntil)  $default,) {final _that = this;
switch (_that) {
case _PromotionModel():
return $default(_that.id,_that.title,_that.badge,_that.establishmentId,_that.validityLabel,_that.description,_that.image,_that.minPurchase,_that.startAt,_that.validUntil);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String badge,  String establishmentId,  String validityLabel,  String description,  String? image,  double minPurchase, @TimestampConverter()  DateTime? startAt, @TimestampConverter()  DateTime? validUntil)?  $default,) {final _that = this;
switch (_that) {
case _PromotionModel() when $default != null:
return $default(_that.id,_that.title,_that.badge,_that.establishmentId,_that.validityLabel,_that.description,_that.image,_that.minPurchase,_that.startAt,_that.validUntil);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PromotionModel extends PromotionModel {
  const _PromotionModel({required this.id, required this.title, this.badge = '', this.establishmentId = '', this.validityLabel = '', this.description = '', this.image, this.minPurchase = 0, @TimestampConverter() this.startAt, @TimestampConverter() this.validUntil}): super._();
  factory _PromotionModel.fromJson(Map<String, dynamic> json) => _$PromotionModelFromJson(json);

@override final  String id;
@override final  String title;
/// Pastille courte affichée à droite de la carte : « -30% », « 2+1 ».
@override@JsonKey() final  String badge;
@override@JsonKey() final  String establishmentId;
@override@JsonKey() final  String validityLabel;
@override@JsonKey() final  String description;
@override final  String? image;
/// Seuil d'achat (« à partir de X € ») d'une réduction en montant ; 0 = aucun.
@override@JsonKey() final  double minPurchase;
@override@TimestampConverter() final  DateTime? startAt;
@override@TimestampConverter() final  DateTime? validUntil;

/// Create a copy of PromotionModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PromotionModelCopyWith<_PromotionModel> get copyWith => __$PromotionModelCopyWithImpl<_PromotionModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PromotionModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PromotionModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.badge, badge) || other.badge == badge)&&(identical(other.establishmentId, establishmentId) || other.establishmentId == establishmentId)&&(identical(other.validityLabel, validityLabel) || other.validityLabel == validityLabel)&&(identical(other.description, description) || other.description == description)&&(identical(other.image, image) || other.image == image)&&(identical(other.minPurchase, minPurchase) || other.minPurchase == minPurchase)&&(identical(other.startAt, startAt) || other.startAt == startAt)&&(identical(other.validUntil, validUntil) || other.validUntil == validUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,badge,establishmentId,validityLabel,description,image,minPurchase,startAt,validUntil);

@override
String toString() {
  return 'PromotionModel(id: $id, title: $title, badge: $badge, establishmentId: $establishmentId, validityLabel: $validityLabel, description: $description, image: $image, minPurchase: $minPurchase, startAt: $startAt, validUntil: $validUntil)';
}


}

/// @nodoc
abstract mixin class _$PromotionModelCopyWith<$Res> implements $PromotionModelCopyWith<$Res> {
  factory _$PromotionModelCopyWith(_PromotionModel value, $Res Function(_PromotionModel) _then) = __$PromotionModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String badge, String establishmentId, String validityLabel, String description, String? image, double minPurchase,@TimestampConverter() DateTime? startAt,@TimestampConverter() DateTime? validUntil
});




}
/// @nodoc
class __$PromotionModelCopyWithImpl<$Res>
    implements _$PromotionModelCopyWith<$Res> {
  __$PromotionModelCopyWithImpl(this._self, this._then);

  final _PromotionModel _self;
  final $Res Function(_PromotionModel) _then;

/// Create a copy of PromotionModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? badge = null,Object? establishmentId = null,Object? validityLabel = null,Object? description = null,Object? image = freezed,Object? minPurchase = null,Object? startAt = freezed,Object? validUntil = freezed,}) {
  return _then(_PromotionModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,badge: null == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String,establishmentId: null == establishmentId ? _self.establishmentId : establishmentId // ignore: cast_nullable_to_non_nullable
as String,validityLabel: null == validityLabel ? _self.validityLabel : validityLabel // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,minPurchase: null == minPurchase ? _self.minPurchase : minPurchase // ignore: cast_nullable_to_non_nullable
as double,startAt: freezed == startAt ? _self.startAt : startAt // ignore: cast_nullable_to_non_nullable
as DateTime?,validUntil: freezed == validUntil ? _self.validUntil : validUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
