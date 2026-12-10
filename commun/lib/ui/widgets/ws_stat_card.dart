import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

/// Carte stat (Figma 477:4343) : bordure 1 ink 20 %, radius 18, padding 8, valeur + libellé centrés, sans fond.
class WsStatCard extends StatelessWidget {
  final String value;
  final String label;

  /// Touche la carte (liste des amis, des abonnés…) ; null = carte inerte.
  final VoidCallback? onTap;
  const WsStatCard({super.key, required this.value, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _card(),
      );

  Widget _card() => Container(
        padding: EdgeInsets.all(formatWidth(WsDimens.statPadding)),
        decoration: BoxDecoration(border: Border.all(color: WsColor.formCardBorder), borderRadius: BorderRadius.circular(r(WsDimens.profileRadius))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(value, style: WsText.statValue, maxLines: 1, overflow: TextOverflow.ellipsis),
          sh(WsDimens.statInnerGap),
          Text(label, style: WsText.statLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}
