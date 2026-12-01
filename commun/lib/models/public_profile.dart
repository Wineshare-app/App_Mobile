import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'post_model.dart';
import 'user_app_data.dart';

part 'public_profile.freezed.dart';

/// Projection lecture seule de users/{uid} pour la page profil (spec §4). Jamais écrite.
@freezed
abstract class PublicProfile with _$PublicProfile {
  const factory PublicProfile({
    required String id,
    @Default('') String firstname,
    @Default('') String lastname,
    String? pseudo,
    SizedImage? avatar,
    String? city,
    String? bio,
    @Default({}) Map<String, int> badgeXp,
    @Default(0) int postCount,
    @Default(0) int wineCount,
    @Default(0) int friendCount,
    @Default(0) int followerCount,
  }) = _PublicProfile;
  const PublicProfile._();

  String get displayName => '$firstname $lastname'.trim();
  String? get avatarUrl => avatar?.compressedUrl ?? avatar?.url;

  factory PublicProfile.fromUser(String id, UserModel<UserAppData> u) {
    final d = u.userData ?? const UserAppData();
    return PublicProfile(
      id: id, firstname: u.firstname ?? '', lastname: u.lastname ?? '', pseudo: u.pseudo, avatar: u.userProfileImage,
      city: d.city, bio: d.bio, badgeXp: d.badgeXp,
      postCount: d.postCount, wineCount: d.wineCount, friendCount: d.friendCount, followerCount: d.followerCount,
    );
  }

  /// Mode dégradé (doc users absent) : identité du snapshot `posts.author`, compteurs 0.
  factory PublicProfile.fromAuthor(PostAuthor a) =>
      PublicProfile(id: a.id, firstname: a.firstname, lastname: a.lastname, avatar: a.userProfileImage);
}
