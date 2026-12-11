import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_model.freezed.dart';
part 'post_model.g.dart';

enum PostMediaType { photo, video }

int asInt(Object? v) => (v as num?)?.toInt() ?? 0;

/// Note d'expérience : entier de 1 à 5, sinon null (une valeur illisible ne doit pas faire tomber le parsing du post).
int? asNote(Object? v) => v is num && v == v.roundToDouble() && v >= 1 && v <= 5 ? v.toInt() : null;

@freezed
abstract class PostMedia with _$PostMedia {
  const factory PostMedia({
    required PostMediaType type,
    required String url,
    String? thumbnailUrl,

    /// Flux HLS à débit adaptatif (`https://stream.mux.com/{playbackId}.m3u8`), écrit par le serveur seul quand l'asset Mux est
    /// prêt ; absent des vidéos antérieures, du seed et d'une vidéo pas encore prête. Jamais écrit par un client.
    String? hlsUrl,
  }) = _PostMedia;
  const PostMedia._();
  factory PostMedia.fromJson(Map<String, dynamic> json) => _$PostMediaFromJson(json);

  /// Image affichée dans le fil (vignette d'une vidéo, sinon l'image elle-même).
  String get previewUrl => thumbnailUrl ?? url;

  /// Sources de lecture d'une vidéo, dans l'ordre d'essai : le flux Mux, puis le fichier d'origine (repli). Le flux n'est suivi
  /// que s'il est en https sur `stream.mux.com` : un client écrit librement `media` à la création d'un post, ce garde-fou limite
  /// un faux `hlsUrl` à un asset Mux.
  List<String> get videoSources => [if (_isMuxStream(hlsUrl)) hlsUrl!, url];
}

bool _isMuxStream(String? url) {
  final uri = url == null ? null : Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host == 'stream.mux.com' && uri.userInfo.isEmpty;
}

/// Snapshot de l'auteur (post) ou de l'expéditeur (commentaire, clé `sender`). Champs alignés sur SocialUser (core).
@freezed
abstract class PostAuthor with _$PostAuthor {
  const factory PostAuthor({
    required String id,
    @Default('') String firstname,
    @Default('') String lastname,
    @Default('') String pseudo,
    SizedImage? userProfileImage,
    String? badge,
  }) = _PostAuthor;
  const PostAuthor._();
  factory PostAuthor.fromJson(Map<String, dynamic> json) => _$PostAuthorFromJson(json);

  /// « Anna Clark ».
  String get displayName => '$firstname $lastname'.trim();
  /// Affiché sur les cartes du fil : le pseudo, sinon le nom complet (posts d'avant ce champ, ou compte sans pseudo).
  String get feedName => pseudo.isNotEmpty ? pseudo : displayName;
  String? get avatarUrl => userProfileImage?.compressedUrl ?? userProfileImage?.url;
}

@freezed
abstract class PostEstablishment with _$PostEstablishment {
  const factory PostEstablishment({required String id, required String name, @Default('') String city, double? lat, double? lng}) = _PostEstablishment;
  factory PostEstablishment.fromJson(Map<String, dynamic> json) => _$PostEstablishmentFromJson(json);
}

/// posts/{id} — cf. spec §2.
@freezed
abstract class PostModel with _$PostModel {
  const factory PostModel({
    required String id,
    required String authorId,
    @Default('') String establishmentId,
    required PostAuthor author,
    required PostEstablishment establishment,

    /// Salon identifié à la place d'un établissement : `establishmentId` est alors vide et `establishment` porte le salon.
    String? salonId,
    String? wineId,
    String? wineName,
    @Default(0) double rating,

    /// Note de l'expérience chez l'établissement (1 à 5), posée par l'auteur seul depuis l'écran de succès ; absente avec « Plus tard ».
    @JsonKey(fromJson: asNote) int? establishmentRating,
    @Default('') String description,
    @Default([]) List<PostMedia> media,
    @TimestampConverter() DateTime? createdAt,
    @JsonKey(fromJson: asInt) @Default(0) int likeCount,
    @JsonKey(fromJson: asInt) @Default(0) int replyCount,
    @JsonKey(fromJson: asInt) @Default(0) int shareCount,
    @Default('published') String status,

    /// Dégustation « à la maison » : `establishmentId` est vide et `establishment` ne porte aucun lieu ni position (le nom affiché est
    /// le libellé « À la maison », côté UI). Écrit à null pour les autres publications (comme `salonId`).
    bool? atHome,

    /// Caviste chez qui la bouteille a été achetée (facultatif, dégustation à la maison seulement). Seul lui est cliquable.
    PostEstablishment? boughtAt,
  }) = _PostModel;
  const PostModel._();

  /// Note de la publication en tant qu'avis : la note d'expérience, sinon celle de la dégustation.
  /// Publication « à la maison » : ni lieu, ni lien, ni position.
  bool get isAtHome => atHome == true;

  double get reviewRating => establishmentRating?.toDouble() ?? rating;

  factory PostModel.fromJson(Map<String, dynamic> json) => _$PostModelFromJson(json);
  factory PostModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => PostModel.fromJson({...doc.data()!, 'id': doc.id});
}
