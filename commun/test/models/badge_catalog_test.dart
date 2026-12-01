import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('progression 200 XP par niveau', () {
    expect(WsBadgeProgress.of(0).level, isNull);
    expect(WsBadgeProgress.of(0).progress, 0);
    final p43 = WsBadgeProgress.of(43);
    expect(p43.level, WsBadgeLevel.debutant); expect(p43.progress, 43); expect(p43.remaining, 157); expect(p43.next, WsBadgeLevel.confirme);
    expect(WsBadgeProgress.of(199).level, WsBadgeLevel.debutant);
    expect(WsBadgeProgress.of(200).level, WsBadgeLevel.confirme);
    final p443 = WsBadgeProgress.of(443);
    expect(p443.level, WsBadgeLevel.expert); expect(p443.level!.number, 3); expect(p443.progress, 43); expect(p443.remaining, 157); expect(p443.next, WsBadgeLevel.maitre);
    final max = WsBadgeProgress.of(1000);
    expect(max.level, WsBadgeLevel.legende); expect(max.isMax, isTrue); expect(max.progress, 200); expect(max.remaining, 0); expect(max.next, isNull);
    expect(WsBadgeProgress.of(-5).level, isNull);
  });
  test('mini-badges : XP > 0, ordre Fidèles · Explorateur · Sommelier', () {
    expect(miniBadgesOf(const {}), isEmpty);
    expect(miniBadgesOf(const {'sommelier': 443, 'fideles': 94, 'explorateur': 0}), [WsBadge.fideles, WsBadge.sommelier]);
    expect(miniBadgesOf(const {'sommelier': 1, 'explorateur': 1, 'fideles': 1, 'inconnu': 9}), [WsBadge.fideles, WsBadge.explorateur, WsBadge.sommelier]);
  });
  test('niveaux : couleur et numéro', () {
    expect(WsBadgeLevel.values.length, 5);
    expect(WsBadgeLevel.expert.color, WsColor.badgeGold);
    expect(WsBadgeLevel.legende.number, 5);
    expect(WsBadge.values.map((b) => b.id), ['sommelier', 'explorateur', 'fideles']);
  });
}
