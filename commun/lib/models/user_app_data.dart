import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_app_data.freezed.dart';
part 'user_app_data.g.dart';

int _asInt(Object? v) => v is num ? v.toInt() : 0;
Map<String, int> _asIntMap(Object? v) =>
    v is Map ? v.map((k, x) => MapEntry(k.toString(), x is num ? x.toInt() : 0)) : const {};

/// Données WineShare de l'utilisateur, stockées sous users/{uid}.userData.
/// firstname/lastname/pseudo/birthdate/userProfileImage vivent à la racine du doc (UserModel skeleton).
/// Compteurs dénormalisés (brique 3, spec §2) : écrits par le client (follow, publication) et par le seed.
@freezed
abstract class UserAppData with _$UserAppData {
  const factory UserAppData({
    String? city,
    String? bio,
    @Default(0) int vipPoints,
    String? referralCode,
    String? referredByCode,
    @Default([]) List<String> badges,
    /// XP cumulé par badge (`WsBadge.id` → xp), cf. badge_catalog.dart.
    @JsonKey(fromJson: _asIntMap) @Default({}) Map<String, int> badgeXp,
    @JsonKey(fromJson: _asInt) @Default(0) int postCount,
    @JsonKey(fromJson: _asInt) @Default(0) int wineCount,
    @JsonKey(fromJson: _asInt) @Default(0) int friendCount,
    @JsonKey(fromJson: _asInt) @Default(0) int followerCount,
    @JsonKey(fromJson: _asInt) @Default(0) int followingCount,
  }) = _UserAppData;

  factory UserAppData.fromJson(Map<String, dynamic> json) => _$UserAppDataFromJson(json);
}
