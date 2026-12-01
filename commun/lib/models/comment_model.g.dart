// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comment_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CommentReplyTo _$CommentReplyToFromJson(Map<String, dynamic> json) =>
    _CommentReplyTo(
      commentId: json['commentId'] as String,
      name: json['name'] as String,
    );

Map<String, dynamic> _$CommentReplyToToJson(_CommentReplyTo instance) =>
    <String, dynamic>{'commentId': instance.commentId, 'name': instance.name};

_CommentModel _$CommentModelFromJson(Map<String, dynamic> json) =>
    _CommentModel(
      id: json['id'] as String? ?? '',
      sender: PostAuthor.fromJson(json['sender'] as Map<String, dynamic>),
      commentary: json['commentary'] as String? ?? '',
      note: (json['note'] as num?)?.toDouble(),
      sendAt: const TimestampConverter().fromJson(json['sendAt']),
      likedBy:
          (json['likedBy'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      likeCount: json['likeCount'] == null ? 0 : asInt(json['likeCount']),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$CommentModelToJson(_CommentModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sender': instance.sender.toJson(),
      'commentary': instance.commentary,
      'note': instance.note,
      'sendAt': const TimestampConverter().toJson(instance.sendAt),
      'likedBy': instance.likedBy,
      'likeCount': instance.likeCount,
      'metadata': instance.metadata,
    };
