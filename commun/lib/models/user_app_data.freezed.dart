// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_app_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserAppData {

 String? get city; String? get bio; int get vipPoints; String? get referralCode; String? get referredByCode; List<String> get badges;/// XP cumulé par badge (`WsBadge.id` → xp), cf. badge_catalog.dart.
@JsonKey(fromJson: _asIntMap) Map<String, int> get badgeXp;@JsonKey(fromJson: _asInt) int get postCount;@JsonKey(fromJson: _asInt) int get wineCount;@JsonKey(fromJson: _asInt) int get friendCount;@JsonKey(fromJson: _asInt) int get followerCount;@JsonKey(fromJson: _asInt) int get followingCount;
/// Create a copy of UserAppData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserAppDataCopyWith<UserAppData> get copyWith => _$UserAppDataCopyWithImpl<UserAppData>(this as UserAppData, _$identity);

  /// Serializes this UserAppData to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserAppData&&(identical(other.city, city) || other.city == city)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.vipPoints, vipPoints) || other.vipPoints == vipPoints)&&(identical(other.referralCode, referralCode) || other.referralCode == referralCode)&&(identical(other.referredByCode, referredByCode) || other.referredByCode == referredByCode)&&const DeepCollectionEquality().equals(other.badges, badges)&&const DeepCollectionEquality().equals(other.badgeXp, badgeXp)&&(identical(other.postCount, postCount) || other.postCount == postCount)&&(identical(other.wineCount, wineCount) || other.wineCount == wineCount)&&(identical(other.friendCount, friendCount) || other.friendCount == friendCount)&&(identical(other.followerCount, followerCount) || other.followerCount == followerCount)&&(identical(other.followingCount, followingCount) || other.followingCount == followingCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,city,bio,vipPoints,referralCode,referredByCode,const DeepCollectionEquality().hash(badges),const DeepCollectionEquality().hash(badgeXp),postCount,wineCount,friendCount,followerCount,followingCount);

@override
String toString() {
  return 'UserAppData(city: $city, bio: $bio, vipPoints: $vipPoints, referralCode: $referralCode, referredByCode: $referredByCode, badges: $badges, badgeXp: $badgeXp, postCount: $postCount, wineCount: $wineCount, friendCount: $friendCount, followerCount: $followerCount, followingCount: $followingCount)';
}


}

/// @nodoc
abstract mixin class $UserAppDataCopyWith<$Res>  {
  factory $UserAppDataCopyWith(UserAppData value, $Res Function(UserAppData) _then) = _$UserAppDataCopyWithImpl;
@useResult
$Res call({
 String? city, String? bio, int vipPoints, String? referralCode, String? referredByCode, List<String> badges,@JsonKey(fromJson: _asIntMap) Map<String, int> badgeXp,@JsonKey(fromJson: _asInt) int postCount,@JsonKey(fromJson: _asInt) int wineCount,@JsonKey(fromJson: _asInt) int friendCount,@JsonKey(fromJson: _asInt) int followerCount,@JsonKey(fromJson: _asInt) int followingCount
});




}
/// @nodoc
class _$UserAppDataCopyWithImpl<$Res>
    implements $UserAppDataCopyWith<$Res> {
  _$UserAppDataCopyWithImpl(this._self, this._then);

  final UserAppData _self;
  final $Res Function(UserAppData) _then;

/// Create a copy of UserAppData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? city = freezed,Object? bio = freezed,Object? vipPoints = null,Object? referralCode = freezed,Object? referredByCode = freezed,Object? badges = null,Object? badgeXp = null,Object? postCount = null,Object? wineCount = null,Object? friendCount = null,Object? followerCount = null,Object? followingCount = null,}) {
  return _then(_self.copyWith(
city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,vipPoints: null == vipPoints ? _self.vipPoints : vipPoints // ignore: cast_nullable_to_non_nullable
as int,referralCode: freezed == referralCode ? _self.referralCode : referralCode // ignore: cast_nullable_to_non_nullable
as String?,referredByCode: freezed == referredByCode ? _self.referredByCode : referredByCode // ignore: cast_nullable_to_non_nullable
as String?,badges: null == badges ? _self.badges : badges // ignore: cast_nullable_to_non_nullable
as List<String>,badgeXp: null == badgeXp ? _self.badgeXp : badgeXp // ignore: cast_nullable_to_non_nullable
as Map<String, int>,postCount: null == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int,wineCount: null == wineCount ? _self.wineCount : wineCount // ignore: cast_nullable_to_non_nullable
as int,friendCount: null == friendCount ? _self.friendCount : friendCount // ignore: cast_nullable_to_non_nullable
as int,followerCount: null == followerCount ? _self.followerCount : followerCount // ignore: cast_nullable_to_non_nullable
as int,followingCount: null == followingCount ? _self.followingCount : followingCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [UserAppData].
extension UserAppDataPatterns on UserAppData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserAppData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserAppData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserAppData value)  $default,){
final _that = this;
switch (_that) {
case _UserAppData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserAppData value)?  $default,){
final _that = this;
switch (_that) {
case _UserAppData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? city,  String? bio,  int vipPoints,  String? referralCode,  String? referredByCode,  List<String> badges, @JsonKey(fromJson: _asIntMap)  Map<String, int> badgeXp, @JsonKey(fromJson: _asInt)  int postCount, @JsonKey(fromJson: _asInt)  int wineCount, @JsonKey(fromJson: _asInt)  int friendCount, @JsonKey(fromJson: _asInt)  int followerCount, @JsonKey(fromJson: _asInt)  int followingCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserAppData() when $default != null:
return $default(_that.city,_that.bio,_that.vipPoints,_that.referralCode,_that.referredByCode,_that.badges,_that.badgeXp,_that.postCount,_that.wineCount,_that.friendCount,_that.followerCount,_that.followingCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? city,  String? bio,  int vipPoints,  String? referralCode,  String? referredByCode,  List<String> badges, @JsonKey(fromJson: _asIntMap)  Map<String, int> badgeXp, @JsonKey(fromJson: _asInt)  int postCount, @JsonKey(fromJson: _asInt)  int wineCount, @JsonKey(fromJson: _asInt)  int friendCount, @JsonKey(fromJson: _asInt)  int followerCount, @JsonKey(fromJson: _asInt)  int followingCount)  $default,) {final _that = this;
switch (_that) {
case _UserAppData():
return $default(_that.city,_that.bio,_that.vipPoints,_that.referralCode,_that.referredByCode,_that.badges,_that.badgeXp,_that.postCount,_that.wineCount,_that.friendCount,_that.followerCount,_that.followingCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? city,  String? bio,  int vipPoints,  String? referralCode,  String? referredByCode,  List<String> badges, @JsonKey(fromJson: _asIntMap)  Map<String, int> badgeXp, @JsonKey(fromJson: _asInt)  int postCount, @JsonKey(fromJson: _asInt)  int wineCount, @JsonKey(fromJson: _asInt)  int friendCount, @JsonKey(fromJson: _asInt)  int followerCount, @JsonKey(fromJson: _asInt)  int followingCount)?  $default,) {final _that = this;
switch (_that) {
case _UserAppData() when $default != null:
return $default(_that.city,_that.bio,_that.vipPoints,_that.referralCode,_that.referredByCode,_that.badges,_that.badgeXp,_that.postCount,_that.wineCount,_that.friendCount,_that.followerCount,_that.followingCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserAppData implements UserAppData {
  const _UserAppData({this.city, this.bio, this.vipPoints = 0, this.referralCode, this.referredByCode, final  List<String> badges = const [], @JsonKey(fromJson: _asIntMap) final  Map<String, int> badgeXp = const {}, @JsonKey(fromJson: _asInt) this.postCount = 0, @JsonKey(fromJson: _asInt) this.wineCount = 0, @JsonKey(fromJson: _asInt) this.friendCount = 0, @JsonKey(fromJson: _asInt) this.followerCount = 0, @JsonKey(fromJson: _asInt) this.followingCount = 0}): _badges = badges,_badgeXp = badgeXp;
  factory _UserAppData.fromJson(Map<String, dynamic> json) => _$UserAppDataFromJson(json);

@override final  String? city;
@override final  String? bio;
@override@JsonKey() final  int vipPoints;
@override final  String? referralCode;
@override final  String? referredByCode;
 final  List<String> _badges;
@override@JsonKey() List<String> get badges {
  if (_badges is EqualUnmodifiableListView) return _badges;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_badges);
}

/// XP cumulé par badge (`WsBadge.id` → xp), cf. badge_catalog.dart.
 final  Map<String, int> _badgeXp;
/// XP cumulé par badge (`WsBadge.id` → xp), cf. badge_catalog.dart.
@override@JsonKey(fromJson: _asIntMap) Map<String, int> get badgeXp {
  if (_badgeXp is EqualUnmodifiableMapView) return _badgeXp;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_badgeXp);
}

@override@JsonKey(fromJson: _asInt) final  int postCount;
@override@JsonKey(fromJson: _asInt) final  int wineCount;
@override@JsonKey(fromJson: _asInt) final  int friendCount;
@override@JsonKey(fromJson: _asInt) final  int followerCount;
@override@JsonKey(fromJson: _asInt) final  int followingCount;

/// Create a copy of UserAppData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserAppDataCopyWith<_UserAppData> get copyWith => __$UserAppDataCopyWithImpl<_UserAppData>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserAppDataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserAppData&&(identical(other.city, city) || other.city == city)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.vipPoints, vipPoints) || other.vipPoints == vipPoints)&&(identical(other.referralCode, referralCode) || other.referralCode == referralCode)&&(identical(other.referredByCode, referredByCode) || other.referredByCode == referredByCode)&&const DeepCollectionEquality().equals(other._badges, _badges)&&const DeepCollectionEquality().equals(other._badgeXp, _badgeXp)&&(identical(other.postCount, postCount) || other.postCount == postCount)&&(identical(other.wineCount, wineCount) || other.wineCount == wineCount)&&(identical(other.friendCount, friendCount) || other.friendCount == friendCount)&&(identical(other.followerCount, followerCount) || other.followerCount == followerCount)&&(identical(other.followingCount, followingCount) || other.followingCount == followingCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,city,bio,vipPoints,referralCode,referredByCode,const DeepCollectionEquality().hash(_badges),const DeepCollectionEquality().hash(_badgeXp),postCount,wineCount,friendCount,followerCount,followingCount);

@override
String toString() {
  return 'UserAppData(city: $city, bio: $bio, vipPoints: $vipPoints, referralCode: $referralCode, referredByCode: $referredByCode, badges: $badges, badgeXp: $badgeXp, postCount: $postCount, wineCount: $wineCount, friendCount: $friendCount, followerCount: $followerCount, followingCount: $followingCount)';
}


}

/// @nodoc
abstract mixin class _$UserAppDataCopyWith<$Res> implements $UserAppDataCopyWith<$Res> {
  factory _$UserAppDataCopyWith(_UserAppData value, $Res Function(_UserAppData) _then) = __$UserAppDataCopyWithImpl;
@override @useResult
$Res call({
 String? city, String? bio, int vipPoints, String? referralCode, String? referredByCode, List<String> badges,@JsonKey(fromJson: _asIntMap) Map<String, int> badgeXp,@JsonKey(fromJson: _asInt) int postCount,@JsonKey(fromJson: _asInt) int wineCount,@JsonKey(fromJson: _asInt) int friendCount,@JsonKey(fromJson: _asInt) int followerCount,@JsonKey(fromJson: _asInt) int followingCount
});




}
/// @nodoc
class __$UserAppDataCopyWithImpl<$Res>
    implements _$UserAppDataCopyWith<$Res> {
  __$UserAppDataCopyWithImpl(this._self, this._then);

  final _UserAppData _self;
  final $Res Function(_UserAppData) _then;

/// Create a copy of UserAppData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? city = freezed,Object? bio = freezed,Object? vipPoints = null,Object? referralCode = freezed,Object? referredByCode = freezed,Object? badges = null,Object? badgeXp = null,Object? postCount = null,Object? wineCount = null,Object? friendCount = null,Object? followerCount = null,Object? followingCount = null,}) {
  return _then(_UserAppData(
city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,vipPoints: null == vipPoints ? _self.vipPoints : vipPoints // ignore: cast_nullable_to_non_nullable
as int,referralCode: freezed == referralCode ? _self.referralCode : referralCode // ignore: cast_nullable_to_non_nullable
as String?,referredByCode: freezed == referredByCode ? _self.referredByCode : referredByCode // ignore: cast_nullable_to_non_nullable
as String?,badges: null == badges ? _self._badges : badges // ignore: cast_nullable_to_non_nullable
as List<String>,badgeXp: null == badgeXp ? _self._badgeXp : badgeXp // ignore: cast_nullable_to_non_nullable
as Map<String, int>,postCount: null == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int,wineCount: null == wineCount ? _self.wineCount : wineCount // ignore: cast_nullable_to_non_nullable
as int,friendCount: null == friendCount ? _self.friendCount : friendCount // ignore: cast_nullable_to_non_nullable
as int,followerCount: null == followerCount ? _self.followerCount : followerCount // ignore: cast_nullable_to_non_nullable
as int,followingCount: null == followingCount ? _self.followingCount : followingCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
