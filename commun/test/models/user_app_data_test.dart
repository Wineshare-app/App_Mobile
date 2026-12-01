import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('défauts', () {
    final d = UserAppData.fromJson(const {});
    expect(d.vipPoints, 0);
    expect(d.badges, isEmpty);
    expect(d.referralCode, isNull);
  });
  test('aller-retour json', () {
    const d = UserAppData(city: 'Paris, France', bio: 'Vins nature', vipPoints: 320, referralCode: 'A7K2PQ', referredByCode: 'ZZZZZZ', badges: ['sommelier']);
    expect(UserAppData.fromJson(d.toJson()), d);
  });
  test('compteurs et badgeXp tolérants', () {
    final d = UserAppData.fromJson(const {});
    expect(d.postCount, 0); expect(d.followerCount, 0); expect(d.badgeXp, isEmpty);
    final e = UserAppData.fromJson(const {'postCount': 3.0, 'badgeXp': {'sommelier': 443.0, 'x': 'nan'}, 'followerCount': '7'});
    expect(e.postCount, 3); expect(e.badgeXp, {'sommelier': 443, 'x': 0}); expect(e.followerCount, 0);
    expect(UserAppData.fromJson(e.toJson()).badgeXp['sommelier'], 443);
  });
}
