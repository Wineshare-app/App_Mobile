import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/view/widget/network_user_row.dart';

/// Pilule « Amis | Invitations » (p-072, p-074) : piste grise, segment actif vert plein, à la largeur
/// du contenu. Port de `EstSegmented` de l'app pro (qui s'étire), jetons `proSegment*` de commun.
class PillSegmented extends StatelessWidget {
  final List<String> labels;
  final int activeIndex;
  final ValueChanged<int> onChanged;
  const PillSegmented({super.key, required this.labels, required this.activeIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final corner = BorderRadius.circular(r(WsDimens.radiusChip));
    return Container(
      height: formatHeight(NetworkDimens.pillHeight),
      padding: EdgeInsets.all(formatWidth(NetworkDimens.pillInset)),
      decoration: BoxDecoration(color: WsColor.proSegmentTrack, borderRadius: corner),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < labels.length; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: Container(
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: formatWidth(NetworkDimens.pillSegmentPadding)),
              decoration: i == activeIndex ? BoxDecoration(color: WsColor.proSegmentActive, borderRadius: corner) : null,
              child: Text(labels[i], style: i == activeIndex ? WsText.proSegmentActive : WsText.proSegmentInactive),
            ),
          ),
      ]),
    );
  }
}
