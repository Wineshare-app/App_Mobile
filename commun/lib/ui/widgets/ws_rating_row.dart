import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';
import 'ws_star_rating.dart';

/// « 4/5 » + 5 étoiles (24 px formulaire Figma 477:6145 / 12 px carte dégustation 477:4462).
class WsRatingRow extends StatelessWidget {
  final double value;
  final ValueChanged<double>? onChanged;
  final double starSize;
  final double starGap;
  final TextStyle? valueStyle;
  const WsRatingRow({super.key, required this.value, this.onChanged, this.starSize = WsDimens.starLarge, this.starGap = WsDimens.starLargeGap, this.valueStyle});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Text('${value.round()}/5', style: valueStyle ?? WsText.ratingValue),
        sw(starGap),
        WsStarRating(value: value, size: starSize, gap: starGap, onChanged: onChanged),
      ]);
}
