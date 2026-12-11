// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'post_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PostMedia _$PostMediaFromJson(Map<String, dynamic> json) => _PostMedia(
  type: $enumDecode(_$PostMediaTypeEnumMap, json['type']),
  url: json['url'] as String,
  thumbnailUrl: json['thumbnailUrl'] as String?,
  hlsUrl: json['hlsUrl'] as String?,
);

Map<String, dynamic> _$PostMediaToJson(_PostMedia instance) =>
    <String, dynamic>{
      'type': _$PostMediaTypeEnumMap[instance.type]!,
      'url': instance.url,
      'thumbnailUrl': instance.thumbnailUrl,
      'hlsUrl': instance.hlsUrl,
    };

const _$PostMediaTypeEnumMap = {
  PostMediaType.photo: 'photo',
  PostMediaType.video: 'video',
};

_PostAuthor _$PostAuthorFromJson(Map<String, dynamic> json) => _PostAuthor(
  id: json['id'] as String,
  firstname: json['firstname'] as String? ?? '',
  lastname: json['lastname'] as String? ?? '',
  pseudo: json['pseudo'] as String? ?? '',
  userProfileImage:
      json['userProfileImage'] == null
          ? null
          : SizedImage.fromJson(
            json['userProfileImage'] as Map<String, dynamic>,
          ),
  badge: json['badge'] as String?,
);

Map<String, dynamic> _$PostAuthorToJson(_PostAuthor instance) =>
    <String, dynamic>{
      'id': instance.id,
      'firstname': instance.firstname,
      'lastname': instance.lastname,
      'pseudo': instance.pseudo,
      'userProfileImage': instance.userProfileImage?.toJson(),
      'badge': instance.badge,
    };

_PostEstablishment _$PostEstablishmentFromJson(Map<String, dynamic> json) =>
    _PostEstablishment(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$PostEstablishmentToJson(_PostEstablishment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'city': instance.city,
      'lat': instance.lat,
      'lng': instance.lng,
    };

_PostModel _$PostModelFromJson(Map<String, dynamic> json) => _PostModel(
  id: json['id'] as String,
  authorId: json['authorId'] as String,
  establishmentId: json['establishmentId'] as String? ?? '',
  author: PostAuthor.fromJson(json['author'] as Map<String, dynamic>),
  establishment: PostEstablishment.fromJson(
    json['establishment'] as Map<String, dynamic>,
  ),
  salonId: json['salonId'] as String?,
  wineId: json['wineId'] as String?,
  wineName: json['wineName'] as String?,
  rating: (json['rating'] as num?)?.toDouble() ?? 0,
  establishmentRating: asNote(json['establishmentRating']),
  description: json['description'] as String? ?? '',
  media:
      (json['media'] as List<dynamic>?)
          ?.map((e) => PostMedia.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  createdAt: const TimestampConverter().fromJson(json['createdAt']),
  likeCount: json['likeCount'] == null ? 0 : asInt(json['likeCount']),
  replyCount: json['replyCount'] == null ? 0 : asInt(json['replyCount']),
  shareCount: json['shareCount'] == null ? 0 : asInt(json['shareCount']),
  status: json['status'] as String? ?? 'published',
  atHome: json['atHome'] as bool?,
  boughtAt:
      json['boughtAt'] == null
          ? null
          : PostEstablishment.fromJson(
            json['boughtAt'] as Map<String, dynamic>,
          ),
);

Map<String, dynamic> _$PostModelToJson(_PostModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'authorId': instance.authorId,
      'establishmentId': instance.establishmentId,
      'author': instance.author.toJson(),
      'establishment': instance.establishment.toJson(),
      'salonId': instance.salonId,
      'wineId': instance.wineId,
      'wineName': instance.wineName,
      'rating': instance.rating,
      'establishmentRating': instance.establishmentRating,
      'description': instance.description,
      'media': instance.media.map((e) => e.toJson()).toList(),
      'createdAt': const TimestampConverter().toJson(instance.createdAt),
      'likeCount': instance.likeCount,
      'replyCount': instance.replyCount,
      'shareCount': instance.shareCount,
      'status': instance.status,
      'atHome': instance.atHome,
      'boughtAt': instance.boughtAt?.toJson(),
    };
