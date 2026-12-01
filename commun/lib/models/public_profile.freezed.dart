// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PublicProfile {

 String get id; String get firstname; String get lastname; String? get pseudo; SizedImage? get avatar; String? get city; String? get bio; Map<String, int> get badgeXp; int get postCount; int get wineCount; int get friendCount; int get followerCount;
/// Create a copy of PublicProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicProfileCopyWith<PublicProfile> get copyWith => _$PublicProfileCopyWithImpl<PublicProfile>(this as PublicProfile, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.firstname, firstname) || other.firstname == firstname)&&(identical(other.lastname, lastname) || other.lastname == lastname)&&(identical(other.pseudo, pseudo) || other.pseudo == pseudo)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.city, city) || other.city == city)&&(identical(other.bio, bio) || other.bio == bio)&&const DeepCollectionEquality().equals(other.badgeXp, badgeXp)&&(identical(other.postCount, postCount) || other.postCount == postCount)&&(identical(other.wineCount, wineCount) || other.wineCount == wineCount)&&(identical(other.friendCount, friendCount) || other.friendCount == friendCount)&&(identical(other.followerCount, followerCount) || other.followerCount == followerCount));
}


@override
int get hashCode => Object.hash(runtimeType,id,firstname,lastname,pseudo,avatar,city,bio,const DeepCollectionEquality().hash(badgeXp),postCount,wineCount,friendCount,followerCount);

@override
String toString() {
  return 'PublicProfile(id: $id, firstname: $firstname, lastname: $lastname, pseudo: $pseudo, avatar: $avatar, city: $city, bio: $bio, badgeXp: $badgeXp, postCount: $postCount, wineCount: $wineCount, friendCount: $friendCount, followerCount: $followerCount)';
}


}

/// @nodoc
abstract mixin class $PublicProfileCopyWith<$Res>  {
  factory $PublicProfileCopyWith(PublicProfile value, $Res Function(PublicProfile) _then) = _$PublicProfileCopyWithImpl;
@useResult
$Res call({
 String id, String firstname, String lastname, String? pseudo, SizedImage? avatar, String? city, String? bio, Map<String, int> badgeXp, int postCount, int wineCount, int friendCount, int followerCount
});


$SizedImageCopyWith<$Res>? get avatar;

}
/// @nodoc
class _$PublicProfileCopyWithImpl<$Res>
    implements $PublicProfileCopyWith<$Res> {
  _$PublicProfileCopyWithImpl(this._self, this._then);

  final PublicProfile _self;
  final $Res Function(PublicProfile) _then;

/// Create a copy of PublicProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? firstname = null,Object? lastname = null,Object? pseudo = freezed,Object? avatar = freezed,Object? city = freezed,Object? bio = freezed,Object? badgeXp = null,Object? postCount = null,Object? wineCount = null,Object? friendCount = null,Object? followerCount = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,firstname: null == firstname ? _self.firstname : firstname // ignore: cast_nullable_to_non_nullable
as String,lastname: null == lastname ? _self.lastname : lastname // ignore: cast_nullable_to_non_nullable
as String,pseudo: freezed == pseudo ? _self.pseudo : pseudo // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as SizedImage?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,badgeXp: null == badgeXp ? _self.badgeXp : badgeXp // ignore: cast_nullable_to_non_nullable
as Map<String, int>,postCount: null == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int,wineCount: null == wineCount ? _self.wineCount : wineCount // ignore: cast_nullable_to_non_nullable
as int,friendCount: null == friendCount ? _self.friendCount : friendCount // ignore: cast_nullable_to_non_nullable
as int,followerCount: null == followerCount ? _self.followerCount : followerCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of PublicProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SizedImageCopyWith<$Res>? get avatar {
    if (_self.avatar == null) {
    return null;
  }

  return $SizedImageCopyWith<$Res>(_self.avatar!, (value) {
    return _then(_self.copyWith(avatar: value));
  });
}
}


/// Adds pattern-matching-related methods to [PublicProfile].
extension PublicProfilePatterns on PublicProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PublicProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PublicProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PublicProfile value)  $default,){
final _that = this;
switch (_that) {
case _PublicProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PublicProfile value)?  $default,){
final _that = this;
switch (_that) {
case _PublicProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String firstname,  String lastname,  String? pseudo,  SizedImage? avatar,  String? city,  String? bio,  Map<String, int> badgeXp,  int postCount,  int wineCount,  int friendCount,  int followerCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PublicProfile() when $default != null:
return $default(_that.id,_that.firstname,_that.lastname,_that.pseudo,_that.avatar,_that.city,_that.bio,_that.badgeXp,_that.postCount,_that.wineCount,_that.friendCount,_that.followerCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String firstname,  String lastname,  String? pseudo,  SizedImage? avatar,  String? city,  String? bio,  Map<String, int> badgeXp,  int postCount,  int wineCount,  int friendCount,  int followerCount)  $default,) {final _that = this;
switch (_that) {
case _PublicProfile():
return $default(_that.id,_that.firstname,_that.lastname,_that.pseudo,_that.avatar,_that.city,_that.bio,_that.badgeXp,_that.postCount,_that.wineCount,_that.friendCount,_that.followerCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String firstname,  String lastname,  String? pseudo,  SizedImage? avatar,  String? city,  String? bio,  Map<String, int> badgeXp,  int postCount,  int wineCount,  int friendCount,  int followerCount)?  $default,) {final _that = this;
switch (_that) {
case _PublicProfile() when $default != null:
return $default(_that.id,_that.firstname,_that.lastname,_that.pseudo,_that.avatar,_that.city,_that.bio,_that.badgeXp,_that.postCount,_that.wineCount,_that.friendCount,_that.followerCount);case _:
  return null;

}
}

}

/// @nodoc


class _PublicProfile extends PublicProfile {
  const _PublicProfile({required this.id, this.firstname = '', this.lastname = '', this.pseudo, this.avatar, this.city, this.bio, final  Map<String, int> badgeXp = const {}, this.postCount = 0, this.wineCount = 0, this.friendCount = 0, this.followerCount = 0}): _badgeXp = badgeXp,super._();
  

@override final  String id;
@override@JsonKey() final  String firstname;
@override@JsonKey() final  String lastname;
@override final  String? pseudo;
@override final  SizedImage? avatar;
@override final  String? city;
@override final  String? bio;
 final  Map<String, int> _badgeXp;
@override@JsonKey() Map<String, int> get badgeXp {
  if (_badgeXp is EqualUnmodifiableMapView) return _badgeXp;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_badgeXp);
}

@override@JsonKey() final  int postCount;
@override@JsonKey() final  int wineCount;
@override@JsonKey() final  int friendCount;
@override@JsonKey() final  int followerCount;

/// Create a copy of PublicProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PublicProfileCopyWith<_PublicProfile> get copyWith => __$PublicProfileCopyWithImpl<_PublicProfile>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PublicProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.firstname, firstname) || other.firstname == firstname)&&(identical(other.lastname, lastname) || other.lastname == lastname)&&(identical(other.pseudo, pseudo) || other.pseudo == pseudo)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.city, city) || other.city == city)&&(identical(other.bio, bio) || other.bio == bio)&&const DeepCollectionEquality().equals(other._badgeXp, _badgeXp)&&(identical(other.postCount, postCount) || other.postCount == postCount)&&(identical(other.wineCount, wineCount) || other.wineCount == wineCount)&&(identical(other.friendCount, friendCount) || other.friendCount == friendCount)&&(identical(other.followerCount, followerCount) || other.followerCount == followerCount));
}


@override
int get hashCode => Object.hash(runtimeType,id,firstname,lastname,pseudo,avatar,city,bio,const DeepCollectionEquality().hash(_badgeXp),postCount,wineCount,friendCount,followerCount);

@override
String toString() {
  return 'PublicProfile(id: $id, firstname: $firstname, lastname: $lastname, pseudo: $pseudo, avatar: $avatar, city: $city, bio: $bio, badgeXp: $badgeXp, postCount: $postCount, wineCount: $wineCount, friendCount: $friendCount, followerCount: $followerCount)';
}


}

/// @nodoc
abstract mixin class _$PublicProfileCopyWith<$Res> implements $PublicProfileCopyWith<$Res> {
  factory _$PublicProfileCopyWith(_PublicProfile value, $Res Function(_PublicProfile) _then) = __$PublicProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String firstname, String lastname, String? pseudo, SizedImage? avatar, String? city, String? bio, Map<String, int> badgeXp, int postCount, int wineCount, int friendCount, int followerCount
});


@override $SizedImageCopyWith<$Res>? get avatar;

}
/// @nodoc
class __$PublicProfileCopyWithImpl<$Res>
    implements _$PublicProfileCopyWith<$Res> {
  __$PublicProfileCopyWithImpl(this._self, this._then);

  final _PublicProfile _self;
  final $Res Function(_PublicProfile) _then;

/// Create a copy of PublicProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? firstname = null,Object? lastname = null,Object? pseudo = freezed,Object? avatar = freezed,Object? city = freezed,Object? bio = freezed,Object? badgeXp = null,Object? postCount = null,Object? wineCount = null,Object? friendCount = null,Object? followerCount = null,}) {
  return _then(_PublicProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,firstname: null == firstname ? _self.firstname : firstname // ignore: cast_nullable_to_non_nullable
as String,lastname: null == lastname ? _self.lastname : lastname // ignore: cast_nullable_to_non_nullable
as String,pseudo: freezed == pseudo ? _self.pseudo : pseudo // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as SizedImage?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,badgeXp: null == badgeXp ? _self._badgeXp : badgeXp // ignore: cast_nullable_to_non_nullable
as Map<String, int>,postCount: null == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int,wineCount: null == wineCount ? _self.wineCount : wineCount // ignore: cast_nullable_to_non_nullable
as int,friendCount: null == friendCount ? _self.friendCount : friendCount // ignore: cast_nullable_to_non_nullable
as int,followerCount: null == followerCount ? _self.followerCount : followerCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of PublicProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SizedImageCopyWith<$Res>? get avatar {
    if (_self.avatar == null) {
    return null;
  }

  return $SizedImageCopyWith<$Res>(_self.avatar!, (value) {
    return _then(_self.copyWith(avatar: value));
  });
}
}

// dart format on
