// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'post_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PostMedia {

 PostMediaType get type; String get url; String? get thumbnailUrl;/// Flux HLS à débit adaptatif (`https://stream.mux.com/{playbackId}.m3u8`), écrit par le serveur seul quand l'asset Mux est
/// prêt ; absent des vidéos antérieures, du seed et d'une vidéo pas encore prête. Jamais écrit par un client.
 String? get hlsUrl;
/// Create a copy of PostMedia
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostMediaCopyWith<PostMedia> get copyWith => _$PostMediaCopyWithImpl<PostMedia>(this as PostMedia, _$identity);

  /// Serializes this PostMedia to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PostMedia;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostMedia&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.thumbnailUrl, _this.thumbnailUrl) || other.thumbnailUrl == _this.thumbnailUrl)&&(identical(other.hlsUrl, _this.hlsUrl) || other.hlsUrl == _this.hlsUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PostMedia;
  return Object.hash(runtimeType,_this.type,_this.url,_this.thumbnailUrl,_this.hlsUrl);
}

@override
String toString() {
  final _this = this as PostMedia;
  return 'PostMedia(type: ${_this.type}, url: ${_this.url}, thumbnailUrl: ${_this.thumbnailUrl}, hlsUrl: ${_this.hlsUrl})';
}


}

/// @nodoc
abstract mixin class $PostMediaCopyWith<$Res>  {
  factory $PostMediaCopyWith(PostMedia value, $Res Function(PostMedia) _then) = _$PostMediaCopyWithImpl;
@useResult
$Res call({
 PostMediaType type, String url, String? thumbnailUrl, String? hlsUrl
});




}
/// @nodoc
class _$PostMediaCopyWithImpl<$Res>
    implements $PostMediaCopyWith<$Res> {
  _$PostMediaCopyWithImpl(this._self, this._then);

  final PostMedia _self;
  final $Res Function(PostMedia) _then;

/// Create a copy of PostMedia
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? url = null,Object? thumbnailUrl = freezed,Object? hlsUrl = freezed,}) {
  return _then(PostMedia(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as PostMediaType,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,thumbnailUrl: freezed == thumbnailUrl ? _self.thumbnailUrl : thumbnailUrl // ignore: cast_nullable_to_non_nullable
as String?,hlsUrl: freezed == hlsUrl ? _self.hlsUrl : hlsUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostMedia].
extension PostMediaPatterns on PostMedia {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostMedia value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostMedia() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostMedia value)  $default,){
final _that = this;
switch (_that) {
case _PostMedia():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostMedia value)?  $default,){
final _that = this;
switch (_that) {
case _PostMedia() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PostMediaType type,  String url,  String? thumbnailUrl,  String? hlsUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostMedia() when $default != null:
return $default(_that.type,_that.url,_that.thumbnailUrl,_that.hlsUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PostMediaType type,  String url,  String? thumbnailUrl,  String? hlsUrl)  $default,) {final _that = this;
switch (_that) {
case _PostMedia():
return $default(_that.type,_that.url,_that.thumbnailUrl,_that.hlsUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PostMediaType type,  String url,  String? thumbnailUrl,  String? hlsUrl)?  $default,) {final _that = this;
switch (_that) {
case _PostMedia() when $default != null:
return $default(_that.type,_that.url,_that.thumbnailUrl,_that.hlsUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostMedia extends PostMedia {
  const _PostMedia({required this.type, required this.url, this.thumbnailUrl, this.hlsUrl}): super._();
  factory _PostMedia.fromJson(Map<String, dynamic> json) => _$PostMediaFromJson(json);

@override final  PostMediaType type;
@override final  String url;
@override final  String? thumbnailUrl;
/// Flux HLS à débit adaptatif (`https://stream.mux.com/{playbackId}.m3u8`), écrit par le serveur seul quand l'asset Mux est
/// prêt ; absent des vidéos antérieures, du seed et d'une vidéo pas encore prête. Jamais écrit par un client.
@override final  String? hlsUrl;

/// Create a copy of PostMedia
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostMediaCopyWith<_PostMedia> get copyWith => __$PostMediaCopyWithImpl<_PostMedia>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostMediaToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostMedia&&(identical(other.type, type) || other.type == type)&&(identical(other.url, url) || other.url == url)&&(identical(other.thumbnailUrl, thumbnailUrl) || other.thumbnailUrl == thumbnailUrl)&&(identical(other.hlsUrl, hlsUrl) || other.hlsUrl == hlsUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,url,thumbnailUrl,hlsUrl);
}

@override
String toString() {
    return 'PostMedia(type: $type, url: $url, thumbnailUrl: $thumbnailUrl, hlsUrl: $hlsUrl)';
}


}

/// @nodoc
abstract mixin class _$PostMediaCopyWith<$Res> implements $PostMediaCopyWith<$Res> {
  factory _$PostMediaCopyWith(_PostMedia value, $Res Function(_PostMedia) _then) = __$PostMediaCopyWithImpl;
@override @useResult
$Res call({
 PostMediaType type, String url, String? thumbnailUrl, String? hlsUrl
});




}
/// @nodoc
class __$PostMediaCopyWithImpl<$Res>
    implements _$PostMediaCopyWith<$Res> {
  __$PostMediaCopyWithImpl(this._self, this._then);

  final _PostMedia _self;
  final $Res Function(_PostMedia) _then;

/// Create a copy of PostMedia
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? url = null,Object? thumbnailUrl = freezed,Object? hlsUrl = freezed,}) {
  return _then(_PostMedia(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as PostMediaType,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,thumbnailUrl: freezed == thumbnailUrl ? _self.thumbnailUrl : thumbnailUrl // ignore: cast_nullable_to_non_nullable
as String?,hlsUrl: freezed == hlsUrl ? _self.hlsUrl : hlsUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PostAuthor {

 String get id; String get firstname; String get lastname; String get pseudo; SizedImage? get userProfileImage; String? get badge;
/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<PostAuthor> get copyWith => _$PostAuthorCopyWithImpl<PostAuthor>(this as PostAuthor, _$identity);

  /// Serializes this PostAuthor to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PostAuthor;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostAuthor&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.firstname, _this.firstname) || other.firstname == _this.firstname)&&(identical(other.lastname, _this.lastname) || other.lastname == _this.lastname)&&(identical(other.pseudo, _this.pseudo) || other.pseudo == _this.pseudo)&&(identical(other.userProfileImage, _this.userProfileImage) || other.userProfileImage == _this.userProfileImage)&&(identical(other.badge, _this.badge) || other.badge == _this.badge));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PostAuthor;
  return Object.hash(runtimeType,_this.id,_this.firstname,_this.lastname,_this.pseudo,_this.userProfileImage,_this.badge);
}

@override
String toString() {
  final _this = this as PostAuthor;
  return 'PostAuthor(id: ${_this.id}, firstname: ${_this.firstname}, lastname: ${_this.lastname}, pseudo: ${_this.pseudo}, userProfileImage: ${_this.userProfileImage}, badge: ${_this.badge})';
}


}

/// @nodoc
abstract mixin class $PostAuthorCopyWith<$Res>  {
  factory $PostAuthorCopyWith(PostAuthor value, $Res Function(PostAuthor) _then) = _$PostAuthorCopyWithImpl;
@useResult
$Res call({
 String id, String firstname, String lastname, String pseudo, SizedImage? userProfileImage, String? badge
});


$SizedImageCopyWith<$Res>? get userProfileImage;

}
/// @nodoc
class _$PostAuthorCopyWithImpl<$Res>
    implements $PostAuthorCopyWith<$Res> {
  _$PostAuthorCopyWithImpl(this._self, this._then);

  final PostAuthor _self;
  final $Res Function(PostAuthor) _then;

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? firstname = null,Object? lastname = null,Object? pseudo = null,Object? userProfileImage = freezed,Object? badge = freezed,}) {
  return _then(PostAuthor(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,firstname: null == firstname ? _self.firstname : firstname // ignore: cast_nullable_to_non_nullable
as String,lastname: null == lastname ? _self.lastname : lastname // ignore: cast_nullable_to_non_nullable
as String,pseudo: null == pseudo ? _self.pseudo : pseudo // ignore: cast_nullable_to_non_nullable
as String,userProfileImage: freezed == userProfileImage ? _self.userProfileImage : userProfileImage // ignore: cast_nullable_to_non_nullable
as SizedImage?,badge: freezed == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SizedImageCopyWith<$Res>? get userProfileImage {
    if (_self.userProfileImage == null) {
    return null;
  }

  return $SizedImageCopyWith<$Res>(_self.userProfileImage!, (value) {
    return _then(_self.copyWith(userProfileImage: value));
  });
}
}


/// Adds pattern-matching-related methods to [PostAuthor].
extension PostAuthorPatterns on PostAuthor {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostAuthor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostAuthor value)  $default,){
final _that = this;
switch (_that) {
case _PostAuthor():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostAuthor value)?  $default,){
final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String firstname,  String lastname,  String pseudo,  SizedImage? userProfileImage,  String? badge)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
return $default(_that.id,_that.firstname,_that.lastname,_that.pseudo,_that.userProfileImage,_that.badge);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String firstname,  String lastname,  String pseudo,  SizedImage? userProfileImage,  String? badge)  $default,) {final _that = this;
switch (_that) {
case _PostAuthor():
return $default(_that.id,_that.firstname,_that.lastname,_that.pseudo,_that.userProfileImage,_that.badge);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String firstname,  String lastname,  String pseudo,  SizedImage? userProfileImage,  String? badge)?  $default,) {final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
return $default(_that.id,_that.firstname,_that.lastname,_that.pseudo,_that.userProfileImage,_that.badge);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostAuthor extends PostAuthor {
  const _PostAuthor({required this.id, this.firstname = '', this.lastname = '', this.pseudo = '', this.userProfileImage, this.badge}): super._();
  factory _PostAuthor.fromJson(Map<String, dynamic> json) => _$PostAuthorFromJson(json);

@override final  String id;
@override@JsonKey() final  String firstname;
@override@JsonKey() final  String lastname;
@override@JsonKey() final  String pseudo;
@override final  SizedImage? userProfileImage;
@override final  String? badge;

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostAuthorCopyWith<_PostAuthor> get copyWith => __$PostAuthorCopyWithImpl<_PostAuthor>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostAuthorToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostAuthor&&(identical(other.id, id) || other.id == id)&&(identical(other.firstname, firstname) || other.firstname == firstname)&&(identical(other.lastname, lastname) || other.lastname == lastname)&&(identical(other.pseudo, pseudo) || other.pseudo == pseudo)&&(identical(other.userProfileImage, userProfileImage) || other.userProfileImage == userProfileImage)&&(identical(other.badge, badge) || other.badge == badge));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,firstname,lastname,pseudo,userProfileImage,badge);
}

@override
String toString() {
    return 'PostAuthor(id: $id, firstname: $firstname, lastname: $lastname, pseudo: $pseudo, userProfileImage: $userProfileImage, badge: $badge)';
}


}

/// @nodoc
abstract mixin class _$PostAuthorCopyWith<$Res> implements $PostAuthorCopyWith<$Res> {
  factory _$PostAuthorCopyWith(_PostAuthor value, $Res Function(_PostAuthor) _then) = __$PostAuthorCopyWithImpl;
@override @useResult
$Res call({
 String id, String firstname, String lastname, String pseudo, SizedImage? userProfileImage, String? badge
});


@override $SizedImageCopyWith<$Res>? get userProfileImage;

}
/// @nodoc
class __$PostAuthorCopyWithImpl<$Res>
    implements _$PostAuthorCopyWith<$Res> {
  __$PostAuthorCopyWithImpl(this._self, this._then);

  final _PostAuthor _self;
  final $Res Function(_PostAuthor) _then;

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? firstname = null,Object? lastname = null,Object? pseudo = null,Object? userProfileImage = freezed,Object? badge = freezed,}) {
  return _then(_PostAuthor(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,firstname: null == firstname ? _self.firstname : firstname // ignore: cast_nullable_to_non_nullable
as String,lastname: null == lastname ? _self.lastname : lastname // ignore: cast_nullable_to_non_nullable
as String,pseudo: null == pseudo ? _self.pseudo : pseudo // ignore: cast_nullable_to_non_nullable
as String,userProfileImage: freezed == userProfileImage ? _self.userProfileImage : userProfileImage // ignore: cast_nullable_to_non_nullable
as SizedImage?,badge: freezed == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SizedImageCopyWith<$Res>? get userProfileImage {
    if (_self.userProfileImage == null) {
    return null;
  }

  return $SizedImageCopyWith<$Res>(_self.userProfileImage!, (value) {
    return _then(_self.copyWith(userProfileImage: value));
  });
}
}


/// @nodoc
mixin _$PostEstablishment {

 String get id; String get name; String get city; double? get lat; double? get lng;
/// Create a copy of PostEstablishment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostEstablishmentCopyWith<PostEstablishment> get copyWith => _$PostEstablishmentCopyWithImpl<PostEstablishment>(this as PostEstablishment, _$identity);

  /// Serializes this PostEstablishment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PostEstablishment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostEstablishment&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PostEstablishment;
  return Object.hash(runtimeType,_this.id,_this.name,_this.city,_this.lat,_this.lng);
}

@override
String toString() {
  final _this = this as PostEstablishment;
  return 'PostEstablishment(id: ${_this.id}, name: ${_this.name}, city: ${_this.city}, lat: ${_this.lat}, lng: ${_this.lng})';
}


}

/// @nodoc
abstract mixin class $PostEstablishmentCopyWith<$Res>  {
  factory $PostEstablishmentCopyWith(PostEstablishment value, $Res Function(PostEstablishment) _then) = _$PostEstablishmentCopyWithImpl;
@useResult
$Res call({
 String id, String name, String city, double? lat, double? lng
});




}
/// @nodoc
class _$PostEstablishmentCopyWithImpl<$Res>
    implements $PostEstablishmentCopyWith<$Res> {
  _$PostEstablishmentCopyWithImpl(this._self, this._then);

  final PostEstablishment _self;
  final $Res Function(PostEstablishment) _then;

/// Create a copy of PostEstablishment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? city = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(PostEstablishment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostEstablishment].
extension PostEstablishmentPatterns on PostEstablishment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostEstablishment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostEstablishment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostEstablishment value)  $default,){
final _that = this;
switch (_that) {
case _PostEstablishment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostEstablishment value)?  $default,){
final _that = this;
switch (_that) {
case _PostEstablishment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String city,  double? lat,  double? lng)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostEstablishment() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String city,  double? lat,  double? lng)  $default,) {final _that = this;
switch (_that) {
case _PostEstablishment():
return $default(_that.id,_that.name,_that.city,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String city,  double? lat,  double? lng)?  $default,) {final _that = this;
switch (_that) {
case _PostEstablishment() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.lat,_that.lng);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostEstablishment implements PostEstablishment {
  const _PostEstablishment({required this.id, required this.name, this.city = '', this.lat, this.lng});
  factory _PostEstablishment.fromJson(Map<String, dynamic> json) => _$PostEstablishmentFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  String city;
@override final  double? lat;
@override final  double? lng;

/// Create a copy of PostEstablishment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostEstablishmentCopyWith<_PostEstablishment> get copyWith => __$PostEstablishmentCopyWithImpl<_PostEstablishment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostEstablishmentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostEstablishment&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,city,lat,lng);
}

@override
String toString() {
    return 'PostEstablishment(id: $id, name: $name, city: $city, lat: $lat, lng: $lng)';
}


}

/// @nodoc
abstract mixin class _$PostEstablishmentCopyWith<$Res> implements $PostEstablishmentCopyWith<$Res> {
  factory _$PostEstablishmentCopyWith(_PostEstablishment value, $Res Function(_PostEstablishment) _then) = __$PostEstablishmentCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String city, double? lat, double? lng
});




}
/// @nodoc
class __$PostEstablishmentCopyWithImpl<$Res>
    implements _$PostEstablishmentCopyWith<$Res> {
  __$PostEstablishmentCopyWithImpl(this._self, this._then);

  final _PostEstablishment _self;
  final $Res Function(_PostEstablishment) _then;

/// Create a copy of PostEstablishment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? city = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(_PostEstablishment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$PostModel {

 String get id; String get authorId; String get establishmentId; PostAuthor get author; PostEstablishment get establishment;/// Salon identifié à la place d'un établissement : `establishmentId` est alors vide et `establishment` porte le salon.
 String? get salonId; String? get wineId; String? get wineName; double get rating;/// Note de l'expérience chez l'établissement (1 à 5), posée par l'auteur seul depuis l'écran de succès ; absente avec « Plus tard ».
@JsonKey(fromJson: asNote) int? get establishmentRating; String get description; List<PostMedia> get media;@TimestampConverter() DateTime? get createdAt;@JsonKey(fromJson: asInt) int get likeCount;@JsonKey(fromJson: asInt) int get replyCount;@JsonKey(fromJson: asInt) int get shareCount; String get status;/// Dégustation « à la maison » : `establishmentId` est vide et `establishment` ne porte aucun lieu ni position (le nom affiché est
/// le libellé « À la maison », côté UI). Écrit à null pour les autres publications (comme `salonId`).
 bool? get atHome;/// Caviste chez qui la bouteille a été achetée (facultatif, dégustation à la maison seulement). Seul lui est cliquable.
 PostEstablishment? get boughtAt;
/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostModelCopyWith<PostModel> get copyWith => _$PostModelCopyWithImpl<PostModel>(this as PostModel, _$identity);

  /// Serializes this PostModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PostModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.authorId, _this.authorId) || other.authorId == _this.authorId)&&(identical(other.establishmentId, _this.establishmentId) || other.establishmentId == _this.establishmentId)&&(identical(other.author, _this.author) || other.author == _this.author)&&(identical(other.establishment, _this.establishment) || other.establishment == _this.establishment)&&(identical(other.salonId, _this.salonId) || other.salonId == _this.salonId)&&(identical(other.wineId, _this.wineId) || other.wineId == _this.wineId)&&(identical(other.wineName, _this.wineName) || other.wineName == _this.wineName)&&(identical(other.rating, _this.rating) || other.rating == _this.rating)&&(identical(other.establishmentRating, _this.establishmentRating) || other.establishmentRating == _this.establishmentRating)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.media, _this.media)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.likeCount, _this.likeCount) || other.likeCount == _this.likeCount)&&(identical(other.replyCount, _this.replyCount) || other.replyCount == _this.replyCount)&&(identical(other.shareCount, _this.shareCount) || other.shareCount == _this.shareCount)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.atHome, _this.atHome) || other.atHome == _this.atHome)&&(identical(other.boughtAt, _this.boughtAt) || other.boughtAt == _this.boughtAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PostModel;
  return Object.hashAll([runtimeType,_this.id,_this.authorId,_this.establishmentId,_this.author,_this.establishment,_this.salonId,_this.wineId,_this.wineName,_this.rating,_this.establishmentRating,_this.description,const DeepCollectionEquality().hash(_this.media),_this.createdAt,_this.likeCount,_this.replyCount,_this.shareCount,_this.status,_this.atHome,_this.boughtAt]);
}

@override
String toString() {
  final _this = this as PostModel;
  return 'PostModel(id: ${_this.id}, authorId: ${_this.authorId}, establishmentId: ${_this.establishmentId}, author: ${_this.author}, establishment: ${_this.establishment}, salonId: ${_this.salonId}, wineId: ${_this.wineId}, wineName: ${_this.wineName}, rating: ${_this.rating}, establishmentRating: ${_this.establishmentRating}, description: ${_this.description}, media: ${_this.media}, createdAt: ${_this.createdAt}, likeCount: ${_this.likeCount}, replyCount: ${_this.replyCount}, shareCount: ${_this.shareCount}, status: ${_this.status}, atHome: ${_this.atHome}, boughtAt: ${_this.boughtAt})';
}


}

/// @nodoc
abstract mixin class $PostModelCopyWith<$Res>  {
  factory $PostModelCopyWith(PostModel value, $Res Function(PostModel) _then) = _$PostModelCopyWithImpl;
@useResult
$Res call({
 String id, String authorId, String establishmentId, PostAuthor author, PostEstablishment establishment, String? salonId, String? wineId, String? wineName, double rating,@JsonKey(fromJson: asNote) int? establishmentRating, String description, List<PostMedia> media,@TimestampConverter() DateTime? createdAt,@JsonKey(fromJson: asInt) int likeCount,@JsonKey(fromJson: asInt) int replyCount,@JsonKey(fromJson: asInt) int shareCount, String status, bool? atHome, PostEstablishment? boughtAt
});


$PostAuthorCopyWith<$Res> get author;$PostEstablishmentCopyWith<$Res> get establishment;$PostEstablishmentCopyWith<$Res>? get boughtAt;

}
/// @nodoc
class _$PostModelCopyWithImpl<$Res>
    implements $PostModelCopyWith<$Res> {
  _$PostModelCopyWithImpl(this._self, this._then);

  final PostModel _self;
  final $Res Function(PostModel) _then;

/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? authorId = null,Object? establishmentId = null,Object? author = null,Object? establishment = null,Object? salonId = freezed,Object? wineId = freezed,Object? wineName = freezed,Object? rating = null,Object? establishmentRating = freezed,Object? description = null,Object? media = null,Object? createdAt = freezed,Object? likeCount = null,Object? replyCount = null,Object? shareCount = null,Object? status = null,Object? atHome = freezed,Object? boughtAt = freezed,}) {
  return _then(PostModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,authorId: null == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as String,establishmentId: null == establishmentId ? _self.establishmentId : establishmentId // ignore: cast_nullable_to_non_nullable
as String,author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as PostAuthor,establishment: null == establishment ? _self.establishment : establishment // ignore: cast_nullable_to_non_nullable
as PostEstablishment,salonId: freezed == salonId ? _self.salonId : salonId // ignore: cast_nullable_to_non_nullable
as String?,wineId: freezed == wineId ? _self.wineId : wineId // ignore: cast_nullable_to_non_nullable
as String?,wineName: freezed == wineName ? _self.wineName : wineName // ignore: cast_nullable_to_non_nullable
as String?,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double,establishmentRating: freezed == establishmentRating ? _self.establishmentRating : establishmentRating // ignore: cast_nullable_to_non_nullable
as int?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,media: null == media ? _self.media : media // ignore: cast_nullable_to_non_nullable
as List<PostMedia>,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,likeCount: null == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int,replyCount: null == replyCount ? _self.replyCount : replyCount // ignore: cast_nullable_to_non_nullable
as int,shareCount: null == shareCount ? _self.shareCount : shareCount // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,atHome: freezed == atHome ? _self.atHome : atHome // ignore: cast_nullable_to_non_nullable
as bool?,boughtAt: freezed == boughtAt ? _self.boughtAt : boughtAt // ignore: cast_nullable_to_non_nullable
as PostEstablishment?,
  ));
}
/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<$Res> get author {
  
  return $PostAuthorCopyWith<$Res>(_self.author, (value) {
    return _then(_self.copyWith(author: value));
  });
}/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostEstablishmentCopyWith<$Res> get establishment {
  
  return $PostEstablishmentCopyWith<$Res>(_self.establishment, (value) {
    return _then(_self.copyWith(establishment: value));
  });
}/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostEstablishmentCopyWith<$Res>? get boughtAt {
    if (_self.boughtAt == null) {
    return null;
  }

  return $PostEstablishmentCopyWith<$Res>(_self.boughtAt!, (value) {
    return _then(_self.copyWith(boughtAt: value));
  });
}
}


/// Adds pattern-matching-related methods to [PostModel].
extension PostModelPatterns on PostModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostModel value)  $default,){
final _that = this;
switch (_that) {
case _PostModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostModel value)?  $default,){
final _that = this;
switch (_that) {
case _PostModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String authorId,  String establishmentId,  PostAuthor author,  PostEstablishment establishment,  String? salonId,  String? wineId,  String? wineName,  double rating, @JsonKey(fromJson: asNote)  int? establishmentRating,  String description,  List<PostMedia> media, @TimestampConverter()  DateTime? createdAt, @JsonKey(fromJson: asInt)  int likeCount, @JsonKey(fromJson: asInt)  int replyCount, @JsonKey(fromJson: asInt)  int shareCount,  String status,  bool? atHome,  PostEstablishment? boughtAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostModel() when $default != null:
return $default(_that.id,_that.authorId,_that.establishmentId,_that.author,_that.establishment,_that.salonId,_that.wineId,_that.wineName,_that.rating,_that.establishmentRating,_that.description,_that.media,_that.createdAt,_that.likeCount,_that.replyCount,_that.shareCount,_that.status,_that.atHome,_that.boughtAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String authorId,  String establishmentId,  PostAuthor author,  PostEstablishment establishment,  String? salonId,  String? wineId,  String? wineName,  double rating, @JsonKey(fromJson: asNote)  int? establishmentRating,  String description,  List<PostMedia> media, @TimestampConverter()  DateTime? createdAt, @JsonKey(fromJson: asInt)  int likeCount, @JsonKey(fromJson: asInt)  int replyCount, @JsonKey(fromJson: asInt)  int shareCount,  String status,  bool? atHome,  PostEstablishment? boughtAt)  $default,) {final _that = this;
switch (_that) {
case _PostModel():
return $default(_that.id,_that.authorId,_that.establishmentId,_that.author,_that.establishment,_that.salonId,_that.wineId,_that.wineName,_that.rating,_that.establishmentRating,_that.description,_that.media,_that.createdAt,_that.likeCount,_that.replyCount,_that.shareCount,_that.status,_that.atHome,_that.boughtAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String authorId,  String establishmentId,  PostAuthor author,  PostEstablishment establishment,  String? salonId,  String? wineId,  String? wineName,  double rating, @JsonKey(fromJson: asNote)  int? establishmentRating,  String description,  List<PostMedia> media, @TimestampConverter()  DateTime? createdAt, @JsonKey(fromJson: asInt)  int likeCount, @JsonKey(fromJson: asInt)  int replyCount, @JsonKey(fromJson: asInt)  int shareCount,  String status,  bool? atHome,  PostEstablishment? boughtAt)?  $default,) {final _that = this;
switch (_that) {
case _PostModel() when $default != null:
return $default(_that.id,_that.authorId,_that.establishmentId,_that.author,_that.establishment,_that.salonId,_that.wineId,_that.wineName,_that.rating,_that.establishmentRating,_that.description,_that.media,_that.createdAt,_that.likeCount,_that.replyCount,_that.shareCount,_that.status,_that.atHome,_that.boughtAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostModel extends PostModel {
  const _PostModel({required this.id, required this.authorId, this.establishmentId = '', required this.author, required this.establishment, this.salonId, this.wineId, this.wineName, this.rating = 0, @JsonKey(fromJson: asNote) this.establishmentRating, this.description = '',  List<PostMedia> media = const [], @TimestampConverter() this.createdAt, @JsonKey(fromJson: asInt) this.likeCount = 0, @JsonKey(fromJson: asInt) this.replyCount = 0, @JsonKey(fromJson: asInt) this.shareCount = 0, this.status = 'published', this.atHome, this.boughtAt}): _media = media,super._();
  factory _PostModel.fromJson(Map<String, dynamic> json) => _$PostModelFromJson(json);

@override final  String id;
@override final  String authorId;
@override@JsonKey() final  String establishmentId;
@override final  PostAuthor author;
@override final  PostEstablishment establishment;
/// Salon identifié à la place d'un établissement : `establishmentId` est alors vide et `establishment` porte le salon.
@override final  String? salonId;
@override final  String? wineId;
@override final  String? wineName;
@override@JsonKey() final  double rating;
/// Note de l'expérience chez l'établissement (1 à 5), posée par l'auteur seul depuis l'écran de succès ; absente avec « Plus tard ».
@override@JsonKey(fromJson: asNote) final  int? establishmentRating;
@override@JsonKey() final  String description;
 final  List<PostMedia> _media;
@override@JsonKey() List<PostMedia> get media {
  if (_media is EqualUnmodifiableListView) return _media;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_media);
}

@override@TimestampConverter() final  DateTime? createdAt;
@override@JsonKey(fromJson: asInt) final  int likeCount;
@override@JsonKey(fromJson: asInt) final  int replyCount;
@override@JsonKey(fromJson: asInt) final  int shareCount;
@override@JsonKey() final  String status;
/// Dégustation « à la maison » : `establishmentId` est vide et `establishment` ne porte aucun lieu ni position (le nom affiché est
/// le libellé « À la maison », côté UI). Écrit à null pour les autres publications (comme `salonId`).
@override final  bool? atHome;
/// Caviste chez qui la bouteille a été achetée (facultatif, dégustation à la maison seulement). Seul lui est cliquable.
@override final  PostEstablishment? boughtAt;

/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostModelCopyWith<_PostModel> get copyWith => __$PostModelCopyWithImpl<_PostModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostModel&&(identical(other.id, id) || other.id == id)&&(identical(other.authorId, authorId) || other.authorId == authorId)&&(identical(other.establishmentId, establishmentId) || other.establishmentId == establishmentId)&&(identical(other.author, author) || other.author == author)&&(identical(other.establishment, establishment) || other.establishment == establishment)&&(identical(other.salonId, salonId) || other.salonId == salonId)&&(identical(other.wineId, wineId) || other.wineId == wineId)&&(identical(other.wineName, wineName) || other.wineName == wineName)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.establishmentRating, establishmentRating) || other.establishmentRating == establishmentRating)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.media, _media)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.likeCount, likeCount) || other.likeCount == likeCount)&&(identical(other.replyCount, replyCount) || other.replyCount == replyCount)&&(identical(other.shareCount, shareCount) || other.shareCount == shareCount)&&(identical(other.status, status) || other.status == status)&&(identical(other.atHome, atHome) || other.atHome == atHome)&&(identical(other.boughtAt, boughtAt) || other.boughtAt == boughtAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,authorId,establishmentId,author,establishment,salonId,wineId,wineName,rating,establishmentRating,description,const DeepCollectionEquality().hash(_media),createdAt,likeCount,replyCount,shareCount,status,atHome,boughtAt]);
}

@override
String toString() {
    return 'PostModel(id: $id, authorId: $authorId, establishmentId: $establishmentId, author: $author, establishment: $establishment, salonId: $salonId, wineId: $wineId, wineName: $wineName, rating: $rating, establishmentRating: $establishmentRating, description: $description, media: $media, createdAt: $createdAt, likeCount: $likeCount, replyCount: $replyCount, shareCount: $shareCount, status: $status, atHome: $atHome, boughtAt: $boughtAt)';
}


}

/// @nodoc
abstract mixin class _$PostModelCopyWith<$Res> implements $PostModelCopyWith<$Res> {
  factory _$PostModelCopyWith(_PostModel value, $Res Function(_PostModel) _then) = __$PostModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String authorId, String establishmentId, PostAuthor author, PostEstablishment establishment, String? salonId, String? wineId, String? wineName, double rating,@JsonKey(fromJson: asNote) int? establishmentRating, String description, List<PostMedia> media,@TimestampConverter() DateTime? createdAt,@JsonKey(fromJson: asInt) int likeCount,@JsonKey(fromJson: asInt) int replyCount,@JsonKey(fromJson: asInt) int shareCount, String status, bool? atHome, PostEstablishment? boughtAt
});


@override $PostAuthorCopyWith<$Res> get author;@override $PostEstablishmentCopyWith<$Res> get establishment;@override $PostEstablishmentCopyWith<$Res>? get boughtAt;

}
/// @nodoc
class __$PostModelCopyWithImpl<$Res>
    implements _$PostModelCopyWith<$Res> {
  __$PostModelCopyWithImpl(this._self, this._then);

  final _PostModel _self;
  final $Res Function(_PostModel) _then;

/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? authorId = null,Object? establishmentId = null,Object? author = null,Object? establishment = null,Object? salonId = freezed,Object? wineId = freezed,Object? wineName = freezed,Object? rating = null,Object? establishmentRating = freezed,Object? description = null,Object? media = null,Object? createdAt = freezed,Object? likeCount = null,Object? replyCount = null,Object? shareCount = null,Object? status = null,Object? atHome = freezed,Object? boughtAt = freezed,}) {
  return _then(_PostModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,authorId: null == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as String,establishmentId: null == establishmentId ? _self.establishmentId : establishmentId // ignore: cast_nullable_to_non_nullable
as String,author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as PostAuthor,establishment: null == establishment ? _self.establishment : establishment // ignore: cast_nullable_to_non_nullable
as PostEstablishment,salonId: freezed == salonId ? _self.salonId : salonId // ignore: cast_nullable_to_non_nullable
as String?,wineId: freezed == wineId ? _self.wineId : wineId // ignore: cast_nullable_to_non_nullable
as String?,wineName: freezed == wineName ? _self.wineName : wineName // ignore: cast_nullable_to_non_nullable
as String?,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double,establishmentRating: freezed == establishmentRating ? _self.establishmentRating : establishmentRating // ignore: cast_nullable_to_non_nullable
as int?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,media: null == media ? _self._media : media // ignore: cast_nullable_to_non_nullable
as List<PostMedia>,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,likeCount: null == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int,replyCount: null == replyCount ? _self.replyCount : replyCount // ignore: cast_nullable_to_non_nullable
as int,shareCount: null == shareCount ? _self.shareCount : shareCount // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,atHome: freezed == atHome ? _self.atHome : atHome // ignore: cast_nullable_to_non_nullable
as bool?,boughtAt: freezed == boughtAt ? _self.boughtAt : boughtAt // ignore: cast_nullable_to_non_nullable
as PostEstablishment?,
  ));
}

/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<$Res> get author {
  
  return $PostAuthorCopyWith<$Res>(_self.author, (value) {
    return _then(_self.copyWith(author: value));
  });
}/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostEstablishmentCopyWith<$Res> get establishment {
  
  return $PostEstablishmentCopyWith<$Res>(_self.establishment, (value) {
    return _then(_self.copyWith(establishment: value));
  });
}/// Create a copy of PostModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostEstablishmentCopyWith<$Res>? get boughtAt {
    if (_self.boughtAt == null) {
    return null;
  }

  return $PostEstablishmentCopyWith<$Res>(_self.boughtAt!, (value) {
    return _then(_self.copyWith(boughtAt: value));
  });
}
}

// dart format on
