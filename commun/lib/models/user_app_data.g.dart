// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_app_data.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserAppData _$UserAppDataFromJson(Map<String, dynamic> json) => _UserAppData(
  city: json['city'] as String?,
  bio: json['bio'] as String?,
  vipPoints: (json['vipPoints'] as num?)?.toInt() ?? 0,
  referralCode: json['referralCode'] as String?,
  referredByCode: json['referredByCode'] as String?,
  badges:
      (json['badges'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  badgeXp: json['badgeXp'] == null ? const {} : _asIntMap(json['badgeXp']),
  postCount: json['postCount'] == null ? 0 : _asInt(json['postCount']),
  wineCount: json['wineCount'] == null ? 0 : _asInt(json['wineCount']),
  friendCount: json['friendCount'] == null ? 0 : _asInt(json['friendCount']),
  followerCount:
      json['followerCount'] == null ? 0 : _asInt(json['followerCount']),
  followingCount:
      json['followingCount'] == null ? 0 : _asInt(json['followingCount']),
);

Map<String, dynamic> _$UserAppDataToJson(_UserAppData instance) =>
    <String, dynamic>{
      'city': instance.city,
      'bio': instance.bio,
      'vipPoints': instance.vipPoints,
      'referralCode': instance.referralCode,
      'referredByCode': instance.referredByCode,
      'badges': instance.badges,
      'badgeXp': instance.badgeXp,
      'postCount': instance.postCount,
      'wineCount': instance.wineCount,
      'friendCount': instance.friendCount,
      'followerCount': instance.followerCount,
      'followingCount': instance.followingCount,
    };
