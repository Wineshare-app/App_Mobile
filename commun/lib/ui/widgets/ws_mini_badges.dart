import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/badge_catalog.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';

/// Mini-badges chevauchés à droite du nom (Figma 477:4313) : pastille 20 colorée par le niveau, icône du badge 10, bordure blanche.
class WsMiniBadges extends StatelessWidget {
  final Map<String, int> badgeXp;
  const WsMiniBadges({super.key, required this.badgeXp});

  @override
  Widget build(BuildContext context) {
    final badges = miniBadgesOf(badgeXp);
    if (badges.isEmpty) return const SizedBox.shrink();
    final size = formatWidth(WsDimens.miniBadge);
    final step = formatWidth(WsDimens.miniBadge - WsDimens.miniBadgeOverlap);
    return SizedBox(
      width: step * (badges.length - 1) + size,
      height: size,
      child: Stack(children: [
        for (var i = 0; i < badges.length; i++)
          Positioned(
            left: step * i,
            child: Container(
              key: const ValueKey('mini-badge-dot'),
              width: size, height: size,
              decoration: BoxDecoration(
                // `miniBadgesOf` ne garde que les badges à xp > 0 : `.level` n'est donc jamais null ici.
                color: WsBadgeProgress.of(badgeXp[badges[i].id] ?? 0).level!.color,
                borderRadius: BorderRadius.circular(r(WsDimens.miniBadgeRadius)),
                border: Border.all(color: WsColor.white, width: 1),
              ),
              child: Icon(badges[i].icon, size: formatWidth(WsDimens.miniBadgeIcon), color: WsColor.white),
            ),
          ),
      ]),
    );
  }
}
