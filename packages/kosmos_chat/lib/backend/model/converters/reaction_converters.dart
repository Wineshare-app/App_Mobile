import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kosmos_chat/backend/model/reaction/reaction_model.dart';

/// Converter pour une liste de réactions.
/// Gère la sérialisation/désérialisation depuis/vers JSON.
/// Rétrocompatible : retourne une liste vide si le champ n'existe pas.
class ListReactionModelJsonConverter
    implements JsonConverter<List<ReactionModel>, Object?> {
  const ListReactionModelJsonConverter();

  @override
  List<ReactionModel> fromJson(Object? json) {
    if (json == null) return [];
    if (json is! List) return [];

    return json
        .map((e) {
          if (e is Map<String, dynamic>) {
            return ReactionModel.fromJson(e);
          }
          return null;
        })
        .whereType<ReactionModel>()
        .toList();
  }

  @override
  Object? toJson(List<ReactionModel> object) {
    if (object.isEmpty) return null;
    return object.map((e) => e.toJson()).toList();
  }
}
