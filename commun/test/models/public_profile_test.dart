import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromUser projette identité + userData', () {
    final u = UserModel<UserAppData>.fromJson({
      'firstname': 'Anna', 'lastname': 'Clark', 'pseudo': 'anna', 'email': 'a@b.c',
      'userProfileImage': {'url': 'u', 'compressedUrl': 'c'},
      'userData': {'city': 'Paris', 'bio': 'hello', 'badgeXp': {'sommelier': 443}, 'postCount': 9, 'followerCount': 1324},
    }, (j) => UserAppData.fromJson((j as Map<String, dynamic>?) ?? {}));
    final p = PublicProfile.fromUser('seed-anna', u);
    expect(p.id, 'seed-anna'); expect(p.displayName, 'Anna Clark'); expect(p.avatarUrl, 'c');
    expect(p.city, 'Paris'); expect(p.badgeXp['sommelier'], 443); expect(p.followerCount, 1324); expect(p.wineCount, 0);
  });
  test('fromUser sans userData ni noms', () {
    final u = UserModel<UserAppData>.fromJson({'email': 'x'}, (j) => UserAppData.fromJson((j as Map<String, dynamic>?) ?? {}));
    final p = PublicProfile.fromUser('u1', u);
    expect(p.displayName, ''); expect(p.avatarUrl, isNull); expect(p.postCount, 0);
  });
  test('fromAuthor = mode dégradé', () {
    final p = PublicProfile.fromAuthor(PostAuthor(id: 'a', firstname: 'Anna', lastname: 'Clark', userProfileImage: SizedImage(url: 'u')));
    expect(p.displayName, 'Anna Clark'); expect(p.avatarUrl, 'u'); expect(p.bio, isNull); expect(p.badgeXp, isEmpty); expect(p.followerCount, 0);
  });
}
