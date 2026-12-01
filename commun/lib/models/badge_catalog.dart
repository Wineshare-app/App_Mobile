import 'package:flutter/material.dart';
import '../ui/theme/ws_color.dart';
import '../ui/theme/ws_glyphs.dart';

/// 200 XP par niveau (spec §3) — barème CDC « à définir avec le client ».
const int kXpPerLevel = 200;

/// Badges (Figma p.7/p.8). Ordre = onglet Badges. `id` = clé de `userData.badgeXp`.
enum WsBadge {
  sommelier(WsGlyphs.glassFilled),
  explorateur(WsGlyphs.magicStarFilled),
  fideles(WsGlyphs.profile2userFilled);

  final IconData icon;
  const WsBadge(this.icon);
  String get id => name;
}

/// Niveaux, du plus bas au plus haut ; couleur par niveau (décision user 16/09).
enum WsBadgeLevel {
  debutant(WsColor.badgeGreen),
  confirme(WsColor.badgeRed),
  expert(WsColor.badgeGold),
  maitre(WsColor.levelMaster),
  legende(WsColor.levelLegend);

  final Color color;
  const WsBadgeLevel(this.color);
  int get number => index + 1;
}

/// xp cumulé → niveau atteint / progression vers le suivant.
class WsBadgeProgress {
  final int xp;
  const WsBadgeProgress(this.xp);
  factory WsBadgeProgress.of(int xp) => WsBadgeProgress(xp < 0 ? 0 : xp);

  int get target => kXpPerLevel;
  WsBadgeLevel? get level {
    if (xp <= 0) return null;
    final i = xp ~/ kXpPerLevel;
    return WsBadgeLevel.values[i >= WsBadgeLevel.values.length ? WsBadgeLevel.values.length - 1 : i];
  }
  bool get isMax => level == WsBadgeLevel.legende;
  WsBadgeLevel? get next => level == null ? WsBadgeLevel.debutant : (isMax ? null : WsBadgeLevel.values[level!.index + 1]);
  int get progress => isMax ? kXpPerLevel : xp % kXpPerLevel;
  int get remaining => kXpPerLevel - progress;
  double get ratio => progress / kXpPerLevel;
  bool reached(WsBadgeLevel l) => level != null && l.index <= level!.index;
}

/// Mini-badges sous le nom : badges à XP > 0, ordre Figma (Fidèles · Explorateur · Sommelier = inverse du catalogue).
List<WsBadge> miniBadgesOf(Map<String, int> badgeXp) =>
    WsBadge.values.reversed.where((b) => (badgeXp[b.id] ?? 0) > 0).toList();
