import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'post_model.dart';

part 'comment_model.freezed.dart';
part 'comment_model.g.dart';

@freezed
abstract class CommentReplyTo with _$CommentReplyTo {
  const factory CommentReplyTo({required String commentId, required String name}) = _CommentReplyTo;
  factory CommentReplyTo.fromJson(Map<String, dynamic> json) => _$CommentReplyToFromJson(json);
}

/// posts/{id}/commentary/{cid} — même layout que kosmos_commentary (sender, commentary, note, sendAt, likedBy, likeCount, metadata).
/// Une réponse « à plat » porte `metadata.replyTo` et pas de `note`.
@freezed
abstract class CommentModel with _$CommentModel {
  const factory CommentModel({
    @Default('') String id,
    required PostAuthor sender,
    @Default('') String commentary,
    double? note,
    @TimestampConverter() DateTime? sendAt,
    @Default([]) List<String> likedBy,
    @JsonKey(fromJson: asInt) @Default(0) int likeCount,
    Map<String, dynamic>? metadata,
  }) = _CommentModel;
  const CommentModel._();
  factory CommentModel.fromJson(Map<String, dynamic> json) => _$CommentModelFromJson(json);
  factory CommentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => CommentModel.fromJson({...doc.data()!, 'id': doc.id});

  CommentReplyTo? get replyTo {
    final raw = metadata?['replyTo'];
    return raw is Map ? CommentReplyTo.fromJson(Map<String, dynamic>.from(raw)) : null;
  }

  bool get isReply => replyTo != null;
}
