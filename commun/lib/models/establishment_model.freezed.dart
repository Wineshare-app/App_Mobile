// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'establishment_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EstablishmentModel {

 String get id; String get name;/// uid du professionnel propriétaire (écrit une seule fois à la création). `null` sur les docs seedés.
 String? get ownerUid; String get type; String get city; String get address; String get postalCode; String get region;/// Nom du département (« Paris », « Rhône »), écrit avec `region` par l'app pro à partir de l'adresse localisée ; sert
/// à la recherche par département. Le code se retrouve dans `postalCode`.
 String get department;/// Pays (« France » : l'app ne couvre que la France et ses territoires), écrit comme `department`.
 String get country;@JsonKey(readValue: _readLat) double? get lat;@JsonKey(readValue: _readLng) double? get lng; List<String> get tags; String get description;/// Heure de fermeture brute du seed (« 22h ») — le libellé « Ouvert jusqu'à 22h » est côté UI.
 String get openUntil; String? get contactEmail; String? get contactPhone; List<String> get images; String? get logoUrl;/// Publication de la fiche côté client ; une fiche neuve reste privée tant que le pro ne la publie pas.
 bool get visible;/// Nom minuscule/sans accent, pour une recherche par préfixe (écrit par le pro, jamais affiché).
 String get nameNormalized;/// mon..sun bruts. Le modèle typé `OpeningHours` arrive en incrément E ; d'ici là aucun converter,
/// donc aucun document ne peut devenir illisible à cause d'un horaire mal formé.
 Map<String, dynamic> get openingHours; bool get partner;/// Abonnement Premium actif : écrit par le serveur (webhook RevenueCat), jamais par un client (règles Firestore).
 bool get premium;/// Établissement fondateur (formule Fondateur, 50 premières places) : posé par le serveur (webhook RevenueCat) à l'achat, à vie ; jamais écrit par un client (règles Firestore).
 bool get founder; double get rating;@JsonKey(fromJson: asInt) int get reviewsCount;
/// Create a copy of EstablishmentModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EstablishmentModelCopyWith<EstablishmentModel> get copyWith => _$EstablishmentModelCopyWithImpl<EstablishmentModel>(this as EstablishmentModel, _$identity);

  /// Serializes this EstablishmentModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EstablishmentModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.ownerUid, ownerUid) || other.ownerUid == ownerUid)&&(identical(other.type, type) || other.type == type)&&(identical(other.city, city) || other.city == city)&&(identical(other.address, address) || other.address == address)&&(identical(other.postalCode, postalCode) || other.postalCode == postalCode)&&(identical(other.region, region) || other.region == region)&&(identical(other.department, department) || other.department == department)&&(identical(other.country, country) || other.country == country)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&const DeepCollectionEquality().equals(other.tags, tags)&&(identical(other.description, description) || other.description == description)&&(identical(other.openUntil, openUntil) || other.openUntil == openUntil)&&(identical(other.contactEmail, contactEmail) || other.contactEmail == contactEmail)&&(identical(other.contactPhone, contactPhone) || other.contactPhone == contactPhone)&&const DeepCollectionEquality().equals(other.images, images)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.visible, visible) || other.visible == visible)&&(identical(other.nameNormalized, nameNormalized) || other.nameNormalized == nameNormalized)&&const DeepCollectionEquality().equals(other.openingHours, openingHours)&&(identical(other.partner, partner) || other.partner == partner)&&(identical(other.premium, premium) || other.premium == premium)&&(identical(other.founder, founder) || other.founder == founder)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.reviewsCount, reviewsCount) || other.reviewsCount == reviewsCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,name,ownerUid,type,city,address,postalCode,region,department,country,lat,lng,const DeepCollectionEquality().hash(tags),description,openUntil,contactEmail,contactPhone,const DeepCollectionEquality().hash(images),logoUrl,visible,nameNormalized,const DeepCollectionEquality().hash(openingHours),partner,premium,founder,rating,reviewsCount]);

@override
String toString() {
  return 'EstablishmentModel(id: $id, name: $name, ownerUid: $ownerUid, type: $type, city: $city, address: $address, postalCode: $postalCode, region: $region, department: $department, country: $country, lat: $lat, lng: $lng, tags: $tags, description: $description, openUntil: $openUntil, contactEmail: $contactEmail, contactPhone: $contactPhone, images: $images, logoUrl: $logoUrl, visible: $visible, nameNormalized: $nameNormalized, openingHours: $openingHours, partner: $partner, premium: $premium, founder: $founder, rating: $rating, reviewsCount: $reviewsCount)';
}


}

/// @nodoc
abstract mixin class $EstablishmentModelCopyWith<$Res>  {
  factory $EstablishmentModelCopyWith(EstablishmentModel value, $Res Function(EstablishmentModel) _then) = _$EstablishmentModelCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? ownerUid, String type, String city, String address, String postalCode, String region, String department, String country,@JsonKey(readValue: _readLat) double? lat,@JsonKey(readValue: _readLng) double? lng, List<String> tags, String description, String openUntil, String? contactEmail, String? contactPhone, List<String> images, String? logoUrl, bool visible, String nameNormalized, Map<String, dynamic> openingHours, bool partner, bool premium, bool founder, double rating,@JsonKey(fromJson: asInt) int reviewsCount
});




}
/// @nodoc
class _$EstablishmentModelCopyWithImpl<$Res>
    implements $EstablishmentModelCopyWith<$Res> {
  _$EstablishmentModelCopyWithImpl(this._self, this._then);

  final EstablishmentModel _self;
  final $Res Function(EstablishmentModel) _then;

/// Create a copy of EstablishmentModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? ownerUid = freezed,Object? type = null,Object? city = null,Object? address = null,Object? postalCode = null,Object? region = null,Object? department = null,Object? country = null,Object? lat = freezed,Object? lng = freezed,Object? tags = null,Object? description = null,Object? openUntil = null,Object? contactEmail = freezed,Object? contactPhone = freezed,Object? images = null,Object? logoUrl = freezed,Object? visible = null,Object? nameNormalized = null,Object? openingHours = null,Object? partner = null,Object? premium = null,Object? founder = null,Object? rating = null,Object? reviewsCount = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,ownerUid: freezed == ownerUid ? _self.ownerUid : ownerUid // ignore: cast_nullable_to_non_nullable
as String?,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,postalCode: null == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,department: null == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String,country: null == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,openUntil: null == openUntil ? _self.openUntil : openUntil // ignore: cast_nullable_to_non_nullable
as String,contactEmail: freezed == contactEmail ? _self.contactEmail : contactEmail // ignore: cast_nullable_to_non_nullable
as String?,contactPhone: freezed == contactPhone ? _self.contactPhone : contactPhone // ignore: cast_nullable_to_non_nullable
as String?,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as List<String>,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,visible: null == visible ? _self.visible : visible // ignore: cast_nullable_to_non_nullable
as bool,nameNormalized: null == nameNormalized ? _self.nameNormalized : nameNormalized // ignore: cast_nullable_to_non_nullable
as String,openingHours: null == openingHours ? _self.openingHours : openingHours // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,partner: null == partner ? _self.partner : partner // ignore: cast_nullable_to_non_nullable
as bool,premium: null == premium ? _self.premium : premium // ignore: cast_nullable_to_non_nullable
as bool,founder: null == founder ? _self.founder : founder // ignore: cast_nullable_to_non_nullable
as bool,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double,reviewsCount: null == reviewsCount ? _self.reviewsCount : reviewsCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [EstablishmentModel].
extension EstablishmentModelPatterns on EstablishmentModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EstablishmentModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EstablishmentModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EstablishmentModel value)  $default,){
final _that = this;
switch (_that) {
case _EstablishmentModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EstablishmentModel value)?  $default,){
final _that = this;
switch (_that) {
case _EstablishmentModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? ownerUid,  String type,  String city,  String address,  String postalCode,  String region,  String department,  String country, @JsonKey(readValue: _readLat)  double? lat, @JsonKey(readValue: _readLng)  double? lng,  List<String> tags,  String description,  String openUntil,  String? contactEmail,  String? contactPhone,  List<String> images,  String? logoUrl,  bool visible,  String nameNormalized,  Map<String, dynamic> openingHours,  bool partner,  bool premium,  bool founder,  double rating, @JsonKey(fromJson: asInt)  int reviewsCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EstablishmentModel() when $default != null:
return $default(_that.id,_that.name,_that.ownerUid,_that.type,_that.city,_that.address,_that.postalCode,_that.region,_that.department,_that.country,_that.lat,_that.lng,_that.tags,_that.description,_that.openUntil,_that.contactEmail,_that.contactPhone,_that.images,_that.logoUrl,_that.visible,_that.nameNormalized,_that.openingHours,_that.partner,_that.premium,_that.founder,_that.rating,_that.reviewsCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? ownerUid,  String type,  String city,  String address,  String postalCode,  String region,  String department,  String country, @JsonKey(readValue: _readLat)  double? lat, @JsonKey(readValue: _readLng)  double? lng,  List<String> tags,  String description,  String openUntil,  String? contactEmail,  String? contactPhone,  List<String> images,  String? logoUrl,  bool visible,  String nameNormalized,  Map<String, dynamic> openingHours,  bool partner,  bool premium,  bool founder,  double rating, @JsonKey(fromJson: asInt)  int reviewsCount)  $default,) {final _that = this;
switch (_that) {
case _EstablishmentModel():
return $default(_that.id,_that.name,_that.ownerUid,_that.type,_that.city,_that.address,_that.postalCode,_that.region,_that.department,_that.country,_that.lat,_that.lng,_that.tags,_that.description,_that.openUntil,_that.contactEmail,_that.contactPhone,_that.images,_that.logoUrl,_that.visible,_that.nameNormalized,_that.openingHours,_that.partner,_that.premium,_that.founder,_that.rating,_that.reviewsCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? ownerUid,  String type,  String city,  String address,  String postalCode,  String region,  String department,  String country, @JsonKey(readValue: _readLat)  double? lat, @JsonKey(readValue: _readLng)  double? lng,  List<String> tags,  String description,  String openUntil,  String? contactEmail,  String? contactPhone,  List<String> images,  String? logoUrl,  bool visible,  String nameNormalized,  Map<String, dynamic> openingHours,  bool partner,  bool premium,  bool founder,  double rating, @JsonKey(fromJson: asInt)  int reviewsCount)?  $default,) {final _that = this;
switch (_that) {
case _EstablishmentModel() when $default != null:
return $default(_that.id,_that.name,_that.ownerUid,_that.type,_that.city,_that.address,_that.postalCode,_that.region,_that.department,_that.country,_that.lat,_that.lng,_that.tags,_that.description,_that.openUntil,_that.contactEmail,_that.contactPhone,_that.images,_that.logoUrl,_that.visible,_that.nameNormalized,_that.openingHours,_that.partner,_that.premium,_that.founder,_that.rating,_that.reviewsCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EstablishmentModel extends EstablishmentModel {
  const _EstablishmentModel({required this.id, required this.name, this.ownerUid, this.type = '', this.city = '', this.address = '', this.postalCode = '', this.region = '', this.department = '', this.country = '', @JsonKey(readValue: _readLat) this.lat, @JsonKey(readValue: _readLng) this.lng, final  List<String> tags = const [], this.description = '', this.openUntil = '', this.contactEmail, this.contactPhone, final  List<String> images = const [], this.logoUrl, this.visible = false, this.nameNormalized = '', final  Map<String, dynamic> openingHours = const {}, this.partner = false, this.premium = false, this.founder = false, this.rating = 0, @JsonKey(fromJson: asInt) this.reviewsCount = 0}): _tags = tags,_images = images,_openingHours = openingHours,super._();
  factory _EstablishmentModel.fromJson(Map<String, dynamic> json) => _$EstablishmentModelFromJson(json);

@override final  String id;
@override final  String name;
/// uid du professionnel propriétaire (écrit une seule fois à la création). `null` sur les docs seedés.
@override final  String? ownerUid;
@override@JsonKey() final  String type;
@override@JsonKey() final  String city;
@override@JsonKey() final  String address;
@override@JsonKey() final  String postalCode;
@override@JsonKey() final  String region;
/// Nom du département (« Paris », « Rhône »), écrit avec `region` par l'app pro à partir de l'adresse localisée ; sert
/// à la recherche par département. Le code se retrouve dans `postalCode`.
@override@JsonKey() final  String department;
/// Pays (« France » : l'app ne couvre que la France et ses territoires), écrit comme `department`.
@override@JsonKey() final  String country;
@override@JsonKey(readValue: _readLat) final  double? lat;
@override@JsonKey(readValue: _readLng) final  double? lng;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

@override@JsonKey() final  String description;
/// Heure de fermeture brute du seed (« 22h ») — le libellé « Ouvert jusqu'à 22h » est côté UI.
@override@JsonKey() final  String openUntil;
@override final  String? contactEmail;
@override final  String? contactPhone;
 final  List<String> _images;
@override@JsonKey() List<String> get images {
  if (_images is EqualUnmodifiableListView) return _images;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_images);
}

@override final  String? logoUrl;
/// Publication de la fiche côté client ; une fiche neuve reste privée tant que le pro ne la publie pas.
@override@JsonKey() final  bool visible;
/// Nom minuscule/sans accent, pour une recherche par préfixe (écrit par le pro, jamais affiché).
@override@JsonKey() final  String nameNormalized;
/// mon..sun bruts. Le modèle typé `OpeningHours` arrive en incrément E ; d'ici là aucun converter,
/// donc aucun document ne peut devenir illisible à cause d'un horaire mal formé.
 final  Map<String, dynamic> _openingHours;
/// mon..sun bruts. Le modèle typé `OpeningHours` arrive en incrément E ; d'ici là aucun converter,
/// donc aucun document ne peut devenir illisible à cause d'un horaire mal formé.
@override@JsonKey() Map<String, dynamic> get openingHours {
  if (_openingHours is EqualUnmodifiableMapView) return _openingHours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_openingHours);
}

@override@JsonKey() final  bool partner;
/// Abonnement Premium actif : écrit par le serveur (webhook RevenueCat), jamais par un client (règles Firestore).
@override@JsonKey() final  bool premium;
/// Établissement fondateur (formule Fondateur, 50 premières places) : posé par le serveur (webhook RevenueCat) à l'achat, à vie ; jamais écrit par un client (règles Firestore).
@override@JsonKey() final  bool founder;
@override@JsonKey() final  double rating;
@override@JsonKey(fromJson: asInt) final  int reviewsCount;

/// Create a copy of EstablishmentModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EstablishmentModelCopyWith<_EstablishmentModel> get copyWith => __$EstablishmentModelCopyWithImpl<_EstablishmentModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EstablishmentModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EstablishmentModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.ownerUid, ownerUid) || other.ownerUid == ownerUid)&&(identical(other.type, type) || other.type == type)&&(identical(other.city, city) || other.city == city)&&(identical(other.address, address) || other.address == address)&&(identical(other.postalCode, postalCode) || other.postalCode == postalCode)&&(identical(other.region, region) || other.region == region)&&(identical(other.department, department) || other.department == department)&&(identical(other.country, country) || other.country == country)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&const DeepCollectionEquality().equals(other._tags, _tags)&&(identical(other.description, description) || other.description == description)&&(identical(other.openUntil, openUntil) || other.openUntil == openUntil)&&(identical(other.contactEmail, contactEmail) || other.contactEmail == contactEmail)&&(identical(other.contactPhone, contactPhone) || other.contactPhone == contactPhone)&&const DeepCollectionEquality().equals(other._images, _images)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.visible, visible) || other.visible == visible)&&(identical(other.nameNormalized, nameNormalized) || other.nameNormalized == nameNormalized)&&const DeepCollectionEquality().equals(other._openingHours, _openingHours)&&(identical(other.partner, partner) || other.partner == partner)&&(identical(other.premium, premium) || other.premium == premium)&&(identical(other.founder, founder) || other.founder == founder)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.reviewsCount, reviewsCount) || other.reviewsCount == reviewsCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,name,ownerUid,type,city,address,postalCode,region,department,country,lat,lng,const DeepCollectionEquality().hash(_tags),description,openUntil,contactEmail,contactPhone,const DeepCollectionEquality().hash(_images),logoUrl,visible,nameNormalized,const DeepCollectionEquality().hash(_openingHours),partner,premium,founder,rating,reviewsCount]);

@override
String toString() {
  return 'EstablishmentModel(id: $id, name: $name, ownerUid: $ownerUid, type: $type, city: $city, address: $address, postalCode: $postalCode, region: $region, department: $department, country: $country, lat: $lat, lng: $lng, tags: $tags, description: $description, openUntil: $openUntil, contactEmail: $contactEmail, contactPhone: $contactPhone, images: $images, logoUrl: $logoUrl, visible: $visible, nameNormalized: $nameNormalized, openingHours: $openingHours, partner: $partner, premium: $premium, founder: $founder, rating: $rating, reviewsCount: $reviewsCount)';
}


}

/// @nodoc
abstract mixin class _$EstablishmentModelCopyWith<$Res> implements $EstablishmentModelCopyWith<$Res> {
  factory _$EstablishmentModelCopyWith(_EstablishmentModel value, $Res Function(_EstablishmentModel) _then) = __$EstablishmentModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? ownerUid, String type, String city, String address, String postalCode, String region, String department, String country,@JsonKey(readValue: _readLat) double? lat,@JsonKey(readValue: _readLng) double? lng, List<String> tags, String description, String openUntil, String? contactEmail, String? contactPhone, List<String> images, String? logoUrl, bool visible, String nameNormalized, Map<String, dynamic> openingHours, bool partner, bool premium, bool founder, double rating,@JsonKey(fromJson: asInt) int reviewsCount
});




}
/// @nodoc
class __$EstablishmentModelCopyWithImpl<$Res>
    implements _$EstablishmentModelCopyWith<$Res> {
  __$EstablishmentModelCopyWithImpl(this._self, this._then);

  final _EstablishmentModel _self;
  final $Res Function(_EstablishmentModel) _then;

/// Create a copy of EstablishmentModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? ownerUid = freezed,Object? type = null,Object? city = null,Object? address = null,Object? postalCode = null,Object? region = null,Object? department = null,Object? country = null,Object? lat = freezed,Object? lng = freezed,Object? tags = null,Object? description = null,Object? openUntil = null,Object? contactEmail = freezed,Object? contactPhone = freezed,Object? images = null,Object? logoUrl = freezed,Object? visible = null,Object? nameNormalized = null,Object? openingHours = null,Object? partner = null,Object? premium = null,Object? founder = null,Object? rating = null,Object? reviewsCount = null,}) {
  return _then(_EstablishmentModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,ownerUid: freezed == ownerUid ? _self.ownerUid : ownerUid // ignore: cast_nullable_to_non_nullable
as String?,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,postalCode: null == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,department: null == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String,country: null == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,openUntil: null == openUntil ? _self.openUntil : openUntil // ignore: cast_nullable_to_non_nullable
as String,contactEmail: freezed == contactEmail ? _self.contactEmail : contactEmail // ignore: cast_nullable_to_non_nullable
as String?,contactPhone: freezed == contactPhone ? _self.contactPhone : contactPhone // ignore: cast_nullable_to_non_nullable
as String?,images: null == images ? _self._images : images // ignore: cast_nullable_to_non_nullable
as List<String>,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,visible: null == visible ? _self.visible : visible // ignore: cast_nullable_to_non_nullable
as bool,nameNormalized: null == nameNormalized ? _self.nameNormalized : nameNormalized // ignore: cast_nullable_to_non_nullable
as String,openingHours: null == openingHours ? _self._openingHours : openingHours // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,partner: null == partner ? _self.partner : partner // ignore: cast_nullable_to_non_nullable
as bool,premium: null == premium ? _self.premium : premium // ignore: cast_nullable_to_non_nullable
as bool,founder: null == founder ? _self.founder : founder // ignore: cast_nullable_to_non_nullable
as bool,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double,reviewsCount: null == reviewsCount ? _self.reviewsCount : reviewsCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
