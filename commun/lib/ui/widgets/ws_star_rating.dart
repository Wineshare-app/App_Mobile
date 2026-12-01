import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';

/// 5 étoiles (Figma 477:5283 : 15 px, pas de 20 px, pleine #FFE436 / vide à 35 %). `onChanged` = saisie.
class WsStarRating extends StatelessWidget {
  final double value;
  final double size;
  final double gap;
  final ValueChanged<double>? onChanged;
  const WsStarRating({super.key, required this.value, this.size = WsDimens.star, this.gap = WsDimens.starGap, this.onChanged});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null ? null : () => onChanged!(i.toDouble()),
            child: Padding(
              padding: EdgeInsets.only(left: i == 1 ? 0 : formatWidth(gap)),
              child: Icon(WsGlyphs.starRoundedFilled, size: formatWidth(size), color: i <= value ? WsColor.star : WsColor.starEmpty),
            ),
          ),
      ]);
}
