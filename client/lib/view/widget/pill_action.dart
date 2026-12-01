import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/view/widget/network_user_row.dart';

/// Bouton pilule compact (p-010, p-074) : « Accepter » plein vert, « Refuser » / « Renvoyer » en contour.
class PillAction extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const PillAction({super.key, required this.label, required this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: formatHeight(NetworkDimens.actionHeight),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: formatWidth(NetworkDimens.actionPadding)),
          decoration: BoxDecoration(
            color: filled ? WsColor.primaryFeed : null,
            border: filled ? null : Border.all(color: WsColor.secondaryButtonBorder),
            borderRadius: BorderRadius.circular(r(WsDimens.radiusChip)),
          ),
          child: Text(label, style: filled ? WsText.publishButton : WsText.publishButtonSecondary),
        ),
      );
}
