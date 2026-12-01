import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/badge_catalog.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';
import 'ws_badge_card.dart';

class WsLevelLabels {
  final String name, condition, mention;
  const WsLevelLabels({required this.name, required this.condition, required this.mention});
}

class WsBadgeSheetLabels {
  final String name, description, levelIndex, progressTo, xp, remaining, allLevels;
  /// Ordre `WsBadgeLevel.values` (Débutant → Légende).
  final List<WsLevelLabels> levels;
  const WsBadgeSheetLabels({required this.name, required this.description, required this.levelIndex, required this.progressTo, required this.xp, required this.remaining, required this.allLevels, required this.levels});
}

/// Ligne « Tous les niveaux » (Figma 477:4729 « Listing niveau ») : pastille 20, nom, condition, mention ; grisée si non atteint.
class WsLevelRow extends StatelessWidget {
  final WsBadge badge;
  final WsBadgeLevel level;
  final bool reached;
  final WsLevelLabels labels;
  const WsLevelRow({super.key, required this.badge, required this.level, required this.reached, required this.labels});

  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minHeight: formatHeight(WsDimens.levelRow)),
        padding: EdgeInsets.symmetric(vertical: formatHeight(WsDimens.sheetBadgeGap)),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: WsColor.border))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Row(children: [
            Opacity(opacity: reached ? 1 : 0.5, child: WsBadgeDot(badge: badge, color: level.color, size: WsDimens.levelDot, iconSize: WsDimens.levelDotIcon)),
            sw(WsDimens.statGap),
            Expanded(child: Text(labels.name, style: reached ? WsText.levelName : WsText.levelNameLocked, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
          sh(WsDimens.statInnerGap),
          Text(labels.condition, style: reached ? WsText.levelCondition : WsText.levelCondition.copyWith(color: WsColor.levelLocked), maxLines: 2, overflow: TextOverflow.ellipsis),
          sh(2),
          Text(labels.mention, style: reached ? WsText.levelMention : WsText.levelMentionLocked, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}

/// Détail d'un badge (Figma 477:4701, p.8) : sheet sous le header (hauteur = écran − top row), grabber, pastille 48,
/// nom, « Niveau 3/5 », description, carte « Progression vers … » (absente au niveau max), « Tous les niveaux » du plus haut au plus bas.
Future<void> showWsBadgeSheet(BuildContext context, {required WsBadge badge, required WsBadgeProgress progress, required WsBadgeSheetLabels labels}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WsColor.feedBackground,
      barrierColor: WsColor.sheetScrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.sheetTopRadius)))),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top - formatHeight(WsDimens.topRowHeight + WsDimens.profileGap)),
      builder: (context) {
        final level = progress.level;
        final color = level?.color ?? WsColor.badgeIdle;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.sheetPadding), formatHeight(10), formatWidth(WsDimens.sheetPadding), formatHeight(WsDimens.sheetPadding)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Center(child: Container(width: formatWidth(44), height: formatHeight(4), decoration: BoxDecoration(color: WsColor.border, borderRadius: BorderRadius.circular(2)))),
              sh(WsDimens.sheetSectionGap),
              Center(child: WsBadgeDot(badge: badge, color: color, size: WsDimens.badgeDot, iconSize: WsDimens.badgeDotIcon)),
              sh(WsDimens.sheetBadgeGap),
              Text(labels.name, style: WsText.sheetBadgeTitle, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
              sh(WsDimens.statInnerGap),
              Text(labels.levelIndex, style: WsText.sheetLevelIndex, textAlign: TextAlign.center),
              sh(WsDimens.sheetBadgeGap),
              Text(labels.description, style: WsText.sheetDescription, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
              if (!progress.isMax) ...[
                sh(WsDimens.sheetSectionGap),
                Container(
                  key: const ValueKey('progress-card'),
                  padding: EdgeInsets.all(formatWidth(WsDimens.badgeCardPadding)),
                  decoration: BoxDecoration(color: WsColor.progressCardBg, border: Border.all(color: WsColor.badgeGold), borderRadius: BorderRadius.circular(r(WsDimens.profileRadius))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(labels.progressTo, style: WsText.progressTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    sh(WsDimens.progressGap),
                    Row(children: [
                      Expanded(child: WsProgressBar(ratio: progress.ratio, color: color, height: WsDimens.progressBarSheet)),
                      sw(WsDimens.progressGap),
                      Text(labels.xp, style: WsText.badgeXp),
                    ]),
                    sh(WsDimens.statInnerGap),
                    Text(labels.remaining, style: WsText.progressHint, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ],
              sh(WsDimens.sheetSectionGap),
              Text(labels.allLevels, style: WsText.sheetSection),
              sh(WsDimens.sheetBadgeGap),
              for (final l in WsBadgeLevel.values.reversed)
                WsLevelRow(badge: badge, level: l, reached: progress.reached(l), labels: labels.levels[l.index]),
            ]),
          ),
        );
      },
    );
