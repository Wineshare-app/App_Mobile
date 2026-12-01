import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/badge_catalog.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

class WsBadgeLabels {
  final String name, description, levelOf, notStarted, xp, levelMax;
  const WsBadgeLabels({required this.name, required this.description, required this.levelOf, required this.notStarted, required this.xp, required this.levelMax});
}

/// Pastille ronde colorée + icône blanche (48 carte / 20 ligne de niveau).
class WsBadgeDot extends StatelessWidget {
  final WsBadge badge;
  final Color color;
  final double size;
  final double iconSize;
  const WsBadgeDot({super.key, required this.badge, required this.color, required this.size, required this.iconSize});

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('badge-dot'),
        width: formatWidth(size), height: formatWidth(size),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(badge.icon, size: formatWidth(iconSize), color: WsColor.white),
      );
}

/// Barre de progression arrondie (piste ink 10 %, remplissage couleur du niveau).
class WsProgressBar extends StatelessWidget {
  final double ratio;
  final Color color;
  final double height;
  const WsProgressBar({super.key, required this.ratio, required this.color, required this.height});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(r(height)),
        child: LinearProgressIndicator(value: ratio.clamp(0.0, 1.0), minHeight: formatHeight(height), backgroundColor: WsColor.progressTrack, valueColor: AlwaysStoppedAnimation(color)),
      );
}

/// Carte de l'onglet Badges (Figma 477:4540 « Cards / Badges ») : pastille 48, titre, « Niveau X », barre + XP, chevron.
class WsBadgeCard extends StatelessWidget {
  final WsBadge badge;
  final WsBadgeProgress progress;
  final WsBadgeLabels labels;
  final VoidCallback? onTap;
  const WsBadgeCard({super.key, required this.badge, required this.progress, required this.labels, this.onTap});

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final color = level?.color ?? WsColor.badgeIdle;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(formatWidth(WsDimens.badgeCardPadding)),
        decoration: BoxDecoration(color: WsColor.postSurface, border: Border.all(color: WsColor.formCardBorder), borderRadius: BorderRadius.circular(r(WsDimens.profileRadius))),
        child: Row(children: [
          WsBadgeDot(badge: badge, color: color, size: WsDimens.badgeDot, iconSize: WsDimens.badgeDotIcon),
          sw(WsDimens.badgeTextGap),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(labels.name, style: WsText.badgeTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              sh(WsDimens.statInnerGap),
              Text(level == null ? labels.notStarted : labels.levelOf, style: WsText.badgeSubtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              sh(WsDimens.progressGap),
              Row(children: [
                Expanded(child: WsProgressBar(ratio: progress.ratio, color: color, height: WsDimens.progressBar)),
                sw(WsDimens.progressGap),
                Flexible(child: Text(progress.isMax ? labels.levelMax : labels.xp, style: WsText.badgeXp, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ]),
          ),
          sw(WsDimens.statGap),
          Icon(WsGlyphs.chevronRight, size: formatWidth(12), color: WsColor.navy50),
        ]),
      ),
    );
  }
}
