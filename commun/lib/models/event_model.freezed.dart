// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'event_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EventModel {

 String get id; String get title;@JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson) EventCategory get category; String get establishmentId; String get establishmentName; String get city; String get address;@TimestampConverter() DateTime? get startAt;@TimestampConverter() DateTime? get endAt;@JsonKey(fromJson: asInt) int get capacity;@JsonKey(fromJson: asInt) int get registeredCount; bool get partner;/// Coût en points VIP ; 0 quand l'événement est gratuit.
@JsonKey(fromJson: asInt) int get vipCost; bool get free;/// Payant sur place (R08), distinct des points VIP ; null = non renseigné.
 bool? get paidOnSite;/// Prix sur place en euros TTC, seulement si `paidOnSite`.
 double? get onSitePrice; String get description; String? get image;/// Lien externe vers la page d'inscription, facultatif ; voir `registrationUri`.
@JsonKey(fromJson: _registrationUrlFromJson) String? get registrationUrl;
/// Create a copy of EventModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EventModelCopyWith<EventModel> get copyWith => _$EventModelCopyWithImpl<EventModel>(this as EventModel, _$identity);

  /// Serializes this EventModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EventModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.category, category) || other.category == category)&&(identical(other.establishmentId, establishmentId) || other.establishmentId == establishmentId)&&(identical(other.establishmentName, establishmentName) || other.establishmentName == establishmentName)&&(identical(other.city, city) || other.city == city)&&(identical(other.address, address) || other.address == address)&&(identical(other.startAt, startAt) || other.startAt == startAt)&&(identical(other.endAt, endAt) || other.endAt == endAt)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.registeredCount, registeredCount) || other.registeredCount == registeredCount)&&(identical(other.partner, partner) || other.partner == partner)&&(identical(other.vipCost, vipCost) || other.vipCost == vipCost)&&(identical(other.free, free) || other.free == free)&&(identical(other.paidOnSite, paidOnSite) || other.paidOnSite == paidOnSite)&&(identical(other.onSitePrice, onSitePrice) || other.onSitePrice == onSitePrice)&&(identical(other.description, description) || other.description == description)&&(identical(other.image, image) || other.image == image)&&(identical(other.registrationUrl, registrationUrl) || other.registrationUrl == registrationUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,title,category,establishmentId,establishmentName,city,address,startAt,endAt,capacity,registeredCount,partner,vipCost,free,paidOnSite,onSitePrice,description,image,registrationUrl]);

@override
String toString() {
  return 'EventModel(id: $id, title: $title, category: $category, establishmentId: $establishmentId, establishmentName: $establishmentName, city: $city, address: $address, startAt: $startAt, endAt: $endAt, capacity: $capacity, registeredCount: $registeredCount, partner: $partner, vipCost: $vipCost, free: $free, paidOnSite: $paidOnSite, onSitePrice: $onSitePrice, description: $description, image: $image, registrationUrl: $registrationUrl)';
}


}

/// @nodoc
abstract mixin class $EventModelCopyWith<$Res>  {
  factory $EventModelCopyWith(EventModel value, $Res Function(EventModel) _then) = _$EventModelCopyWithImpl;
@useResult
$Res call({
 String id, String title,@JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson) EventCategory category, String establishmentId, String establishmentName, String city, String address,@TimestampConverter() DateTime? startAt,@TimestampConverter() DateTime? endAt,@JsonKey(fromJson: asInt) int capacity,@JsonKey(fromJson: asInt) int registeredCount, bool partner,@JsonKey(fromJson: asInt) int vipCost, bool free, bool? paidOnSite, double? onSitePrice, String description, String? image,@JsonKey(fromJson: _registrationUrlFromJson) String? registrationUrl
});




}
/// @nodoc
class _$EventModelCopyWithImpl<$Res>
    implements $EventModelCopyWith<$Res> {
  _$EventModelCopyWithImpl(this._self, this._then);

  final EventModel _self;
  final $Res Function(EventModel) _then;

/// Create a copy of EventModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? category = null,Object? establishmentId = null,Object? establishmentName = null,Object? city = null,Object? address = null,Object? startAt = freezed,Object? endAt = freezed,Object? capacity = null,Object? registeredCount = null,Object? partner = null,Object? vipCost = null,Object? free = null,Object? paidOnSite = freezed,Object? onSitePrice = freezed,Object? description = null,Object? image = freezed,Object? registrationUrl = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as EventCategory,establishmentId: null == establishmentId ? _self.establishmentId : establishmentId // ignore: cast_nullable_to_non_nullable
as String,establishmentName: null == establishmentName ? _self.establishmentName : establishmentName // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,startAt: freezed == startAt ? _self.startAt : startAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endAt: freezed == endAt ? _self.endAt : endAt // ignore: cast_nullable_to_non_nullable
as DateTime?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,registeredCount: null == registeredCount ? _self.registeredCount : registeredCount // ignore: cast_nullable_to_non_nullable
as int,partner: null == partner ? _self.partner : partner // ignore: cast_nullable_to_non_nullable
as bool,vipCost: null == vipCost ? _self.vipCost : vipCost // ignore: cast_nullable_to_non_nullable
as int,free: null == free ? _self.free : free // ignore: cast_nullable_to_non_nullable
as bool,paidOnSite: freezed == paidOnSite ? _self.paidOnSite : paidOnSite // ignore: cast_nullable_to_non_nullable
as bool?,onSitePrice: freezed == onSitePrice ? _self.onSitePrice : onSitePrice // ignore: cast_nullable_to_non_nullable
as double?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,registrationUrl: freezed == registrationUrl ? _self.registrationUrl : registrationUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [EventModel].
extension EventModelPatterns on EventModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EventModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EventModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EventModel value)  $default,){
final _that = this;
switch (_that) {
case _EventModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EventModel value)?  $default,){
final _that = this;
switch (_that) {
case _EventModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title, @JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson)  EventCategory category,  String establishmentId,  String establishmentName,  String city,  String address, @TimestampConverter()  DateTime? startAt, @TimestampConverter()  DateTime? endAt, @JsonKey(fromJson: asInt)  int capacity, @JsonKey(fromJson: asInt)  int registeredCount,  bool partner, @JsonKey(fromJson: asInt)  int vipCost,  bool free,  bool? paidOnSite,  double? onSitePrice,  String description,  String? image, @JsonKey(fromJson: _registrationUrlFromJson)  String? registrationUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EventModel() when $default != null:
return $default(_that.id,_that.title,_that.category,_that.establishmentId,_that.establishmentName,_that.city,_that.address,_that.startAt,_that.endAt,_that.capacity,_that.registeredCount,_that.partner,_that.vipCost,_that.free,_that.paidOnSite,_that.onSitePrice,_that.description,_that.image,_that.registrationUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title, @JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson)  EventCategory category,  String establishmentId,  String establishmentName,  String city,  String address, @TimestampConverter()  DateTime? startAt, @TimestampConverter()  DateTime? endAt, @JsonKey(fromJson: asInt)  int capacity, @JsonKey(fromJson: asInt)  int registeredCount,  bool partner, @JsonKey(fromJson: asInt)  int vipCost,  bool free,  bool? paidOnSite,  double? onSitePrice,  String description,  String? image, @JsonKey(fromJson: _registrationUrlFromJson)  String? registrationUrl)  $default,) {final _that = this;
switch (_that) {
case _EventModel():
return $default(_that.id,_that.title,_that.category,_that.establishmentId,_that.establishmentName,_that.city,_that.address,_that.startAt,_that.endAt,_that.capacity,_that.registeredCount,_that.partner,_that.vipCost,_that.free,_that.paidOnSite,_that.onSitePrice,_that.description,_that.image,_that.registrationUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title, @JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson)  EventCategory category,  String establishmentId,  String establishmentName,  String city,  String address, @TimestampConverter()  DateTime? startAt, @TimestampConverter()  DateTime? endAt, @JsonKey(fromJson: asInt)  int capacity, @JsonKey(fromJson: asInt)  int registeredCount,  bool partner, @JsonKey(fromJson: asInt)  int vipCost,  bool free,  bool? paidOnSite,  double? onSitePrice,  String description,  String? image, @JsonKey(fromJson: _registrationUrlFromJson)  String? registrationUrl)?  $default,) {final _that = this;
switch (_that) {
case _EventModel() when $default != null:
return $default(_that.id,_that.title,_that.category,_that.establishmentId,_that.establishmentName,_that.city,_that.address,_that.startAt,_that.endAt,_that.capacity,_that.registeredCount,_that.partner,_that.vipCost,_that.free,_that.paidOnSite,_that.onSitePrice,_that.description,_that.image,_that.registrationUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EventModel extends EventModel {
  const _EventModel({required this.id, required this.title, @JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson) this.category = EventCategory.unknown, this.establishmentId = '', this.establishmentName = '', this.city = '', this.address = '', @TimestampConverter() this.startAt, @TimestampConverter() this.endAt, @JsonKey(fromJson: asInt) this.capacity = 0, @JsonKey(fromJson: asInt) this.registeredCount = 0, this.partner = false, @JsonKey(fromJson: asInt) this.vipCost = 0, this.free = false, this.paidOnSite, this.onSitePrice, this.description = '', this.image, @JsonKey(fromJson: _registrationUrlFromJson) this.registrationUrl}): super._();
  factory _EventModel.fromJson(Map<String, dynamic> json) => _$EventModelFromJson(json);

@override final  String id;
@override final  String title;
@override@JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson) final  EventCategory category;
@override@JsonKey() final  String establishmentId;
@override@JsonKey() final  String establishmentName;
@override@JsonKey() final  String city;
@override@JsonKey() final  String address;
@override@TimestampConverter() final  DateTime? startAt;
@override@TimestampConverter() final  DateTime? endAt;
@override@JsonKey(fromJson: asInt) final  int capacity;
@override@JsonKey(fromJson: asInt) final  int registeredCount;
@override@JsonKey() final  bool partner;
/// Coût en points VIP ; 0 quand l'événement est gratuit.
@override@JsonKey(fromJson: asInt) final  int vipCost;
@override@JsonKey() final  bool free;
/// Payant sur place (R08), distinct des points VIP ; null = non renseigné.
@override final  bool? paidOnSite;
/// Prix sur place en euros TTC, seulement si `paidOnSite`.
@override final  double? onSitePrice;
@override@JsonKey() final  String description;
@override final  String? image;
/// Lien externe vers la page d'inscription, facultatif ; voir `registrationUri`.
@override@JsonKey(fromJson: _registrationUrlFromJson) final  String? registrationUrl;

/// Create a copy of EventModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EventModelCopyWith<_EventModel> get copyWith => __$EventModelCopyWithImpl<_EventModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EventModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EventModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.category, category) || other.category == category)&&(identical(other.establishmentId, establishmentId) || other.establishmentId == establishmentId)&&(identical(other.establishmentName, establishmentName) || other.establishmentName == establishmentName)&&(identical(other.city, city) || other.city == city)&&(identical(other.address, address) || other.address == address)&&(identical(other.startAt, startAt) || other.startAt == startAt)&&(identical(other.endAt, endAt) || other.endAt == endAt)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.registeredCount, registeredCount) || other.registeredCount == registeredCount)&&(identical(other.partner, partner) || other.partner == partner)&&(identical(other.vipCost, vipCost) || other.vipCost == vipCost)&&(identical(other.free, free) || other.free == free)&&(identical(other.paidOnSite, paidOnSite) || other.paidOnSite == paidOnSite)&&(identical(other.onSitePrice, onSitePrice) || other.onSitePrice == onSitePrice)&&(identical(other.description, description) || other.description == description)&&(identical(other.image, image) || other.image == image)&&(identical(other.registrationUrl, registrationUrl) || other.registrationUrl == registrationUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,title,category,establishmentId,establishmentName,city,address,startAt,endAt,capacity,registeredCount,partner,vipCost,free,paidOnSite,onSitePrice,description,image,registrationUrl]);

@override
String toString() {
  return 'EventModel(id: $id, title: $title, category: $category, establishmentId: $establishmentId, establishmentName: $establishmentName, city: $city, address: $address, startAt: $startAt, endAt: $endAt, capacity: $capacity, registeredCount: $registeredCount, partner: $partner, vipCost: $vipCost, free: $free, paidOnSite: $paidOnSite, onSitePrice: $onSitePrice, description: $description, image: $image, registrationUrl: $registrationUrl)';
}


}

/// @nodoc
abstract mixin class _$EventModelCopyWith<$Res> implements $EventModelCopyWith<$Res> {
  factory _$EventModelCopyWith(_EventModel value, $Res Function(_EventModel) _then) = __$EventModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String title,@JsonKey(fromJson: _categoryFromJson, toJson: _categoryToJson) EventCategory category, String establishmentId, String establishmentName, String city, String address,@TimestampConverter() DateTime? startAt,@TimestampConverter() DateTime? endAt,@JsonKey(fromJson: asInt) int capacity,@JsonKey(fromJson: asInt) int registeredCount, bool partner,@JsonKey(fromJson: asInt) int vipCost, bool free, bool? paidOnSite, double? onSitePrice, String description, String? image,@JsonKey(fromJson: _registrationUrlFromJson) String? registrationUrl
});




}
/// @nodoc
class __$EventModelCopyWithImpl<$Res>
    implements _$EventModelCopyWith<$Res> {
  __$EventModelCopyWithImpl(this._self, this._then);

  final _EventModel _self;
  final $Res Function(_EventModel) _then;

/// Create a copy of EventModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? category = null,Object? establishmentId = null,Object? establishmentName = null,Object? city = null,Object? address = null,Object? startAt = freezed,Object? endAt = freezed,Object? capacity = null,Object? registeredCount = null,Object? partner = null,Object? vipCost = null,Object? free = null,Object? paidOnSite = freezed,Object? onSitePrice = freezed,Object? description = null,Object? image = freezed,Object? registrationUrl = freezed,}) {
  return _then(_EventModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as EventCategory,establishmentId: null == establishmentId ? _self.establishmentId : establishmentId // ignore: cast_nullable_to_non_nullable
as String,establishmentName: null == establishmentName ? _self.establishmentName : establishmentName // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,startAt: freezed == startAt ? _self.startAt : startAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endAt: freezed == endAt ? _self.endAt : endAt // ignore: cast_nullable_to_non_nullable
as DateTime?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,registeredCount: null == registeredCount ? _self.registeredCount : registeredCount // ignore: cast_nullable_to_non_nullable
as int,partner: null == partner ? _self.partner : partner // ignore: cast_nullable_to_non_nullable
as bool,vipCost: null == vipCost ? _self.vipCost : vipCost // ignore: cast_nullable_to_non_nullable
as int,free: null == free ? _self.free : free // ignore: cast_nullable_to_non_nullable
as bool,paidOnSite: freezed == paidOnSite ? _self.paidOnSite : paidOnSite // ignore: cast_nullable_to_non_nullable
as bool?,onSitePrice: freezed == onSitePrice ? _self.onSitePrice : onSitePrice // ignore: cast_nullable_to_non_nullable
as double?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,registrationUrl: freezed == registrationUrl ? _self.registrationUrl : registrationUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
