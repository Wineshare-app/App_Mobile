import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

class WsChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const WsChip({super.key, required this.label, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r(WsDimens.radiusChip)),
        child: Container(
          height: formatHeight(WsDimens.chipHeight),
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estChipPadding)),
          decoration: BoxDecoration(
            color: selected ? WsColor.primaryFeed : WsColor.estChipBg,
            borderRadius: BorderRadius.circular(r(WsDimens.radiusChip)),
          ),
          // `alignment` ferait s'étendre le Container à la largeur dispo (chips pleine largeur dans un Wrap) :
          // Center + widthFactor garde le chip à la taille de son texte tout en centrant verticalement.
          child: Center(widthFactor: 1, child: Text(label, style: selected ? WsText.eventChipSelected : WsText.estTag)),
        ),
      );
}
