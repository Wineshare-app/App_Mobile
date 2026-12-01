import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

enum WsSectionTabsStyle { settings, profile }

/// Onglets soulignés (p.4 Publications/Dégustations/Badges, p.47 Tous/Mes réservations).
/// `profile` = Figma 477:1212 : medium 12, actif #476525 + trait 2, inactif 50 % + trait 1.
class WsSectionTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final WsSectionTabsStyle style;
  const WsSectionTabs({super.key, required this.labels, required this.index, required this.onChanged, this.style = WsSectionTabsStyle.settings});

  @override
  Widget build(BuildContext context) {
    final profile = style == WsSectionTabsStyle.profile;
    return Row(
      // Trait actif 2 px / inactif 1 px : sans ça le `Row` centre chaque colonne sur sa propre hauteur et le
      // trait inactif flotte 0,5 px au-dessus du bas. Aligner tous les traits sur le même bord bas.
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: formatHeight(profile ? WsDimens.tabPadding : 10)),
                  child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: profile
                          ? (i == index ? WsText.tabLabel : WsText.tabLabelInactive)
                          : (i == index ? WsText.semiBold(13, color: WsColor.primaryDark) : WsText.medium(13, color: WsColor.textSecondary))),
                ),
                Container(
                  height: profile ? (i == index ? WsDimens.tabActiveLine : WsDimens.tabInactiveLine) : 2,
                  color: profile ? (i == index ? WsColor.primaryFeed : WsColor.tabInactive) : (i == index ? WsColor.primary : WsColor.border),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
