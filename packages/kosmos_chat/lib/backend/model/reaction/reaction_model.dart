import 'package:freezed_annotation/freezed_annotation.dart';

part 'reaction_model.freezed.dart';
part 'reaction_model.g.dart';

/// Modèle représentant une réaction sur un message.
///
/// Chaque réaction contient :
/// - [emoji] : L'emoji de la réaction (❤️, 😂, 😮, 😢, 😡, 👍)
/// - [userIds] : Liste des IDs des utilisateurs ayant réagi avec cet emoji
@freezed
class ReactionModel with _$ReactionModel {
  const factory ReactionModel({
    required String emoji,
    @Default([]) List<String> userIds,
  }) = _ReactionModel;

  factory ReactionModel.fromJson(Map<String, dynamic> json) =>
      _$ReactionModelFromJson(json);
}

/// Constantes pour les emojis de réaction disponibles
class ReactionEmojis {
  static const String heart = '❤️';
  static const String laugh = '😂';
  static const String wow = '😮';
  static const String sad = '😢';
  static const String angry = '😡';
  static const String thumbsUp = '👍';

  static const List<String> all = [
    heart,
    laugh,
    wow,
    sad,
    angry,
    thumbsUp,
  ];
}
