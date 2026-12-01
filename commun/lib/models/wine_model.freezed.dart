// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wine_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WineModel {

 String get id; String get name; String get region; String get appellation; String get country;/// « rouge », « blanc », « rose », « petillant » — libre côté seed.
 String get color; double? get bottlePrice; double? get glassPrice; String? get image; List<String> get establishmentIds;
/// Create a copy of WineModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WineModelCopyWith<WineModel> get copyWith => _$WineModelCopyWithImpl<WineModel>(this as WineModel, _$identity);

  /// Serializes this WineModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WineModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.region, region) || other.region == region)&&(identical(other.appellation, appellation) || other.appellation == appellation)&&(identical(other.country, country) || other.country == country)&&(identical(other.color, color) || other.color == color)&&(identical(other.bottlePrice, bottlePrice) || other.bottlePrice == bottlePrice)&&(identical(other.glassPrice, glassPrice) || other.glassPrice == glassPrice)&&(identical(other.image, image) || other.image == image)&&const DeepCollectionEquality().equals(other.establishmentIds, establishmentIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,region,appellation,country,color,bottlePrice,glassPrice,image,const DeepCollectionEquality().hash(establishmentIds));

@override
String toString() {
  return 'WineModel(id: $id, name: $name, region: $region, appellation: $appellation, country: $country, color: $color, bottlePrice: $bottlePrice, glassPrice: $glassPrice, image: $image, establishmentIds: $establishmentIds)';
}


}

/// @nodoc
abstract mixin class $WineModelCopyWith<$Res>  {
  factory $WineModelCopyWith(WineModel value, $Res Function(WineModel) _then) = _$WineModelCopyWithImpl;
@useResult
$Res call({
 String id, String name, String region, String appellation, String country, String color, double? bottlePrice, double? glassPrice, String? image, List<String> establishmentIds
});




}
/// @nodoc
class _$WineModelCopyWithImpl<$Res>
    implements $WineModelCopyWith<$Res> {
  _$WineModelCopyWithImpl(this._self, this._then);

  final WineModel _self;
  final $Res Function(WineModel) _then;

/// Create a copy of WineModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? region = null,Object? appellation = null,Object? country = null,Object? color = null,Object? bottlePrice = freezed,Object? glassPrice = freezed,Object? image = freezed,Object? establishmentIds = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,appellation: null == appellation ? _self.appellation : appellation // ignore: cast_nullable_to_non_nullable
as String,country: null == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,bottlePrice: freezed == bottlePrice ? _self.bottlePrice : bottlePrice // ignore: cast_nullable_to_non_nullable
as double?,glassPrice: freezed == glassPrice ? _self.glassPrice : glassPrice // ignore: cast_nullable_to_non_nullable
as double?,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,establishmentIds: null == establishmentIds ? _self.establishmentIds : establishmentIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [WineModel].
extension WineModelPatterns on WineModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WineModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WineModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WineModel value)  $default,){
final _that = this;
switch (_that) {
case _WineModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WineModel value)?  $default,){
final _that = this;
switch (_that) {
case _WineModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String region,  String appellation,  String country,  String color,  double? bottlePrice,  double? glassPrice,  String? image,  List<String> establishmentIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WineModel() when $default != null:
return $default(_that.id,_that.name,_that.region,_that.appellation,_that.country,_that.color,_that.bottlePrice,_that.glassPrice,_that.image,_that.establishmentIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String region,  String appellation,  String country,  String color,  double? bottlePrice,  double? glassPrice,  String? image,  List<String> establishmentIds)  $default,) {final _that = this;
switch (_that) {
case _WineModel():
return $default(_that.id,_that.name,_that.region,_that.appellation,_that.country,_that.color,_that.bottlePrice,_that.glassPrice,_that.image,_that.establishmentIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String region,  String appellation,  String country,  String color,  double? bottlePrice,  double? glassPrice,  String? image,  List<String> establishmentIds)?  $default,) {final _that = this;
switch (_that) {
case _WineModel() when $default != null:
return $default(_that.id,_that.name,_that.region,_that.appellation,_that.country,_that.color,_that.bottlePrice,_that.glassPrice,_that.image,_that.establishmentIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WineModel extends WineModel {
  const _WineModel({required this.id, required this.name, this.region = '', this.appellation = '', this.country = '', this.color = '', this.bottlePrice, this.glassPrice, this.image, final  List<String> establishmentIds = const []}): _establishmentIds = establishmentIds,super._();
  factory _WineModel.fromJson(Map<String, dynamic> json) => _$WineModelFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  String region;
@override@JsonKey() final  String appellation;
@override@JsonKey() final  String country;
/// « rouge », « blanc », « rose », « petillant » — libre côté seed.
@override@JsonKey() final  String color;
@override final  double? bottlePrice;
@override final  double? glassPrice;
@override final  String? image;
 final  List<String> _establishmentIds;
@override@JsonKey() List<String> get establishmentIds {
  if (_establishmentIds is EqualUnmodifiableListView) return _establishmentIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_establishmentIds);
}


/// Create a copy of WineModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WineModelCopyWith<_WineModel> get copyWith => __$WineModelCopyWithImpl<_WineModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WineModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WineModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.region, region) || other.region == region)&&(identical(other.appellation, appellation) || other.appellation == appellation)&&(identical(other.country, country) || other.country == country)&&(identical(other.color, color) || other.color == color)&&(identical(other.bottlePrice, bottlePrice) || other.bottlePrice == bottlePrice)&&(identical(other.glassPrice, glassPrice) || other.glassPrice == glassPrice)&&(identical(other.image, image) || other.image == image)&&const DeepCollectionEquality().equals(other._establishmentIds, _establishmentIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,region,appellation,country,color,bottlePrice,glassPrice,image,const DeepCollectionEquality().hash(_establishmentIds));

@override
String toString() {
  return 'WineModel(id: $id, name: $name, region: $region, appellation: $appellation, country: $country, color: $color, bottlePrice: $bottlePrice, glassPrice: $glassPrice, image: $image, establishmentIds: $establishmentIds)';
}


}

/// @nodoc
abstract mixin class _$WineModelCopyWith<$Res> implements $WineModelCopyWith<$Res> {
  factory _$WineModelCopyWith(_WineModel value, $Res Function(_WineModel) _then) = __$WineModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String region, String appellation, String country, String color, double? bottlePrice, double? glassPrice, String? image, List<String> establishmentIds
});




}
/// @nodoc
class __$WineModelCopyWithImpl<$Res>
    implements _$WineModelCopyWith<$Res> {
  __$WineModelCopyWithImpl(this._self, this._then);

  final _WineModel _self;
  final $Res Function(_WineModel) _then;

/// Create a copy of WineModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? region = null,Object? appellation = null,Object? country = null,Object? color = null,Object? bottlePrice = freezed,Object? glassPrice = freezed,Object? image = freezed,Object? establishmentIds = null,}) {
  return _then(_WineModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,appellation: null == appellation ? _self.appellation : appellation // ignore: cast_nullable_to_non_nullable
as String,country: null == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,bottlePrice: freezed == bottlePrice ? _self.bottlePrice : bottlePrice // ignore: cast_nullable_to_non_nullable
as double?,glassPrice: freezed == glassPrice ? _self.glassPrice : glassPrice // ignore: cast_nullable_to_non_nullable
as double?,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,establishmentIds: null == establishmentIds ? _self._establishmentIds : establishmentIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
