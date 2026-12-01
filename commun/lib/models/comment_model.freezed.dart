// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'comment_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CommentReplyTo {

 String get commentId; String get name;
/// Create a copy of CommentReplyTo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommentReplyToCopyWith<CommentReplyTo> get copyWith => _$CommentReplyToCopyWithImpl<CommentReplyTo>(this as CommentReplyTo, _$identity);

  /// Serializes this CommentReplyTo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CommentReplyTo&&(identical(other.commentId, commentId) || other.commentId == commentId)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,commentId,name);

@override
String toString() {
  return 'CommentReplyTo(commentId: $commentId, name: $name)';
}


}

/// @nodoc
abstract mixin class $CommentReplyToCopyWith<$Res>  {
  factory $CommentReplyToCopyWith(CommentReplyTo value, $Res Function(CommentReplyTo) _then) = _$CommentReplyToCopyWithImpl;
@useResult
$Res call({
 String commentId, String name
});




}
/// @nodoc
class _$CommentReplyToCopyWithImpl<$Res>
    implements $CommentReplyToCopyWith<$Res> {
  _$CommentReplyToCopyWithImpl(this._self, this._then);

  final CommentReplyTo _self;
  final $Res Function(CommentReplyTo) _then;

/// Create a copy of CommentReplyTo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? commentId = null,Object? name = null,}) {
  return _then(_self.copyWith(
commentId: null == commentId ? _self.commentId : commentId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CommentReplyTo].
extension CommentReplyToPatterns on CommentReplyTo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CommentReplyTo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CommentReplyTo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CommentReplyTo value)  $default,){
final _that = this;
switch (_that) {
case _CommentReplyTo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CommentReplyTo value)?  $default,){
final _that = this;
switch (_that) {
case _CommentReplyTo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String commentId,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CommentReplyTo() when $default != null:
return $default(_that.commentId,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String commentId,  String name)  $default,) {final _that = this;
switch (_that) {
case _CommentReplyTo():
return $default(_that.commentId,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String commentId,  String name)?  $default,) {final _that = this;
switch (_that) {
case _CommentReplyTo() when $default != null:
return $default(_that.commentId,_that.name);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CommentReplyTo implements CommentReplyTo {
  const _CommentReplyTo({required this.commentId, required this.name});
  factory _CommentReplyTo.fromJson(Map<String, dynamic> json) => _$CommentReplyToFromJson(json);

@override final  String commentId;
@override final  String name;

/// Create a copy of CommentReplyTo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CommentReplyToCopyWith<_CommentReplyTo> get copyWith => __$CommentReplyToCopyWithImpl<_CommentReplyTo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CommentReplyToToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CommentReplyTo&&(identical(other.commentId, commentId) || other.commentId == commentId)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,commentId,name);

@override
String toString() {
  return 'CommentReplyTo(commentId: $commentId, name: $name)';
}


}

/// @nodoc
abstract mixin class _$CommentReplyToCopyWith<$Res> implements $CommentReplyToCopyWith<$Res> {
  factory _$CommentReplyToCopyWith(_CommentReplyTo value, $Res Function(_CommentReplyTo) _then) = __$CommentReplyToCopyWithImpl;
@override @useResult
$Res call({
 String commentId, String name
});




}
/// @nodoc
class __$CommentReplyToCopyWithImpl<$Res>
    implements _$CommentReplyToCopyWith<$Res> {
  __$CommentReplyToCopyWithImpl(this._self, this._then);

  final _CommentReplyTo _self;
  final $Res Function(_CommentReplyTo) _then;

/// Create a copy of CommentReplyTo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? commentId = null,Object? name = null,}) {
  return _then(_CommentReplyTo(
commentId: null == commentId ? _self.commentId : commentId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CommentModel {

 String get id; PostAuthor get sender; String get commentary; double? get note;@TimestampConverter() DateTime? get sendAt; List<String> get likedBy;@JsonKey(fromJson: asInt) int get likeCount; Map<String, dynamic>? get metadata;
/// Create a copy of CommentModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommentModelCopyWith<CommentModel> get copyWith => _$CommentModelCopyWithImpl<CommentModel>(this as CommentModel, _$identity);

  /// Serializes this CommentModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CommentModel&&(identical(other.id, id) || other.id == id)&&(identical(other.sender, sender) || other.sender == sender)&&(identical(other.commentary, commentary) || other.commentary == commentary)&&(identical(other.note, note) || other.note == note)&&(identical(other.sendAt, sendAt) || other.sendAt == sendAt)&&const DeepCollectionEquality().equals(other.likedBy, likedBy)&&(identical(other.likeCount, likeCount) || other.likeCount == likeCount)&&const DeepCollectionEquality().equals(other.metadata, metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,sender,commentary,note,sendAt,const DeepCollectionEquality().hash(likedBy),likeCount,const DeepCollectionEquality().hash(metadata));

@override
String toString() {
  return 'CommentModel(id: $id, sender: $sender, commentary: $commentary, note: $note, sendAt: $sendAt, likedBy: $likedBy, likeCount: $likeCount, metadata: $metadata)';
}


}

/// @nodoc
abstract mixin class $CommentModelCopyWith<$Res>  {
  factory $CommentModelCopyWith(CommentModel value, $Res Function(CommentModel) _then) = _$CommentModelCopyWithImpl;
@useResult
$Res call({
 String id, PostAuthor sender, String commentary, double? note,@TimestampConverter() DateTime? sendAt, List<String> likedBy,@JsonKey(fromJson: asInt) int likeCount, Map<String, dynamic>? metadata
});


$PostAuthorCopyWith<$Res> get sender;

}
/// @nodoc
class _$CommentModelCopyWithImpl<$Res>
    implements $CommentModelCopyWith<$Res> {
  _$CommentModelCopyWithImpl(this._self, this._then);

  final CommentModel _self;
  final $Res Function(CommentModel) _then;

/// Create a copy of CommentModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? sender = null,Object? commentary = null,Object? note = freezed,Object? sendAt = freezed,Object? likedBy = null,Object? likeCount = null,Object? metadata = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,sender: null == sender ? _self.sender : sender // ignore: cast_nullable_to_non_nullable
as PostAuthor,commentary: null == commentary ? _self.commentary : commentary // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as double?,sendAt: freezed == sendAt ? _self.sendAt : sendAt // ignore: cast_nullable_to_non_nullable
as DateTime?,likedBy: null == likedBy ? _self.likedBy : likedBy // ignore: cast_nullable_to_non_nullable
as List<String>,likeCount: null == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int,metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}
/// Create a copy of CommentModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<$Res> get sender {
  
  return $PostAuthorCopyWith<$Res>(_self.sender, (value) {
    return _then(_self.copyWith(sender: value));
  });
}
}


/// Adds pattern-matching-related methods to [CommentModel].
extension CommentModelPatterns on CommentModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CommentModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CommentModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CommentModel value)  $default,){
final _that = this;
switch (_that) {
case _CommentModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CommentModel value)?  $default,){
final _that = this;
switch (_that) {
case _CommentModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  PostAuthor sender,  String commentary,  double? note, @TimestampConverter()  DateTime? sendAt,  List<String> likedBy, @JsonKey(fromJson: asInt)  int likeCount,  Map<String, dynamic>? metadata)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CommentModel() when $default != null:
return $default(_that.id,_that.sender,_that.commentary,_that.note,_that.sendAt,_that.likedBy,_that.likeCount,_that.metadata);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  PostAuthor sender,  String commentary,  double? note, @TimestampConverter()  DateTime? sendAt,  List<String> likedBy, @JsonKey(fromJson: asInt)  int likeCount,  Map<String, dynamic>? metadata)  $default,) {final _that = this;
switch (_that) {
case _CommentModel():
return $default(_that.id,_that.sender,_that.commentary,_that.note,_that.sendAt,_that.likedBy,_that.likeCount,_that.metadata);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  PostAuthor sender,  String commentary,  double? note, @TimestampConverter()  DateTime? sendAt,  List<String> likedBy, @JsonKey(fromJson: asInt)  int likeCount,  Map<String, dynamic>? metadata)?  $default,) {final _that = this;
switch (_that) {
case _CommentModel() when $default != null:
return $default(_that.id,_that.sender,_that.commentary,_that.note,_that.sendAt,_that.likedBy,_that.likeCount,_that.metadata);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CommentModel extends CommentModel {
  const _CommentModel({this.id = '', required this.sender, this.commentary = '', this.note, @TimestampConverter() this.sendAt, final  List<String> likedBy = const [], @JsonKey(fromJson: asInt) this.likeCount = 0, final  Map<String, dynamic>? metadata}): _likedBy = likedBy,_metadata = metadata,super._();
  factory _CommentModel.fromJson(Map<String, dynamic> json) => _$CommentModelFromJson(json);

@override@JsonKey() final  String id;
@override final  PostAuthor sender;
@override@JsonKey() final  String commentary;
@override final  double? note;
@override@TimestampConverter() final  DateTime? sendAt;
 final  List<String> _likedBy;
@override@JsonKey() List<String> get likedBy {
  if (_likedBy is EqualUnmodifiableListView) return _likedBy;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_likedBy);
}

@override@JsonKey(fromJson: asInt) final  int likeCount;
 final  Map<String, dynamic>? _metadata;
@override Map<String, dynamic>? get metadata {
  final value = _metadata;
  if (value == null) return null;
  if (_metadata is EqualUnmodifiableMapView) return _metadata;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of CommentModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CommentModelCopyWith<_CommentModel> get copyWith => __$CommentModelCopyWithImpl<_CommentModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CommentModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CommentModel&&(identical(other.id, id) || other.id == id)&&(identical(other.sender, sender) || other.sender == sender)&&(identical(other.commentary, commentary) || other.commentary == commentary)&&(identical(other.note, note) || other.note == note)&&(identical(other.sendAt, sendAt) || other.sendAt == sendAt)&&const DeepCollectionEquality().equals(other._likedBy, _likedBy)&&(identical(other.likeCount, likeCount) || other.likeCount == likeCount)&&const DeepCollectionEquality().equals(other._metadata, _metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,sender,commentary,note,sendAt,const DeepCollectionEquality().hash(_likedBy),likeCount,const DeepCollectionEquality().hash(_metadata));

@override
String toString() {
  return 'CommentModel(id: $id, sender: $sender, commentary: $commentary, note: $note, sendAt: $sendAt, likedBy: $likedBy, likeCount: $likeCount, metadata: $metadata)';
}


}

/// @nodoc
abstract mixin class _$CommentModelCopyWith<$Res> implements $CommentModelCopyWith<$Res> {
  factory _$CommentModelCopyWith(_CommentModel value, $Res Function(_CommentModel) _then) = __$CommentModelCopyWithImpl;
@override @useResult
$Res call({
 String id, PostAuthor sender, String commentary, double? note,@TimestampConverter() DateTime? sendAt, List<String> likedBy,@JsonKey(fromJson: asInt) int likeCount, Map<String, dynamic>? metadata
});


@override $PostAuthorCopyWith<$Res> get sender;

}
/// @nodoc
class __$CommentModelCopyWithImpl<$Res>
    implements _$CommentModelCopyWith<$Res> {
  __$CommentModelCopyWithImpl(this._self, this._then);

  final _CommentModel _self;
  final $Res Function(_CommentModel) _then;

/// Create a copy of CommentModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? sender = null,Object? commentary = null,Object? note = freezed,Object? sendAt = freezed,Object? likedBy = null,Object? likeCount = null,Object? metadata = freezed,}) {
  return _then(_CommentModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,sender: null == sender ? _self.sender : sender // ignore: cast_nullable_to_non_nullable
as PostAuthor,commentary: null == commentary ? _self.commentary : commentary // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as double?,sendAt: freezed == sendAt ? _self.sendAt : sendAt // ignore: cast_nullable_to_non_nullable
as DateTime?,likedBy: null == likedBy ? _self._likedBy : likedBy // ignore: cast_nullable_to_non_nullable
as List<String>,likeCount: null == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int,metadata: freezed == metadata ? _self._metadata : metadata // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}

/// Create a copy of CommentModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<$Res> get sender {
  
  return $PostAuthorCopyWith<$Res>(_self.sender, (value) {
    return _then(_self.copyWith(sender: value));
  });
}
}

// dart format on
