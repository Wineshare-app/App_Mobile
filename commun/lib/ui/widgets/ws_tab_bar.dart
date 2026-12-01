import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

class WsTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const WsTabItem({required this.label, required this.icon, required this.activeIcon});
}

/// Barre d'onglets basse (p.13, p.36) : 5 items, actif = icône pleine verte + label vert, inactif = trait.
class WsTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<WsTabItem> items;
  const WsTabBar({super.key, required this.index, required this.onTap, required this.items});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: WsColor.surface,
          border: Border(top: BorderSide(color: WsColor.border.withValues(alpha: .5), width: .5)),
        ),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        height: formatHeight(WsDimens.tabBarHeight) + MediaQuery.of(context).padding.bottom,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _icon(i == index ? items[i].activeIcon : items[i].icon, i == index ? WsColor.primaryDark : WsColor.primary),
                    sh(4),
                    _label(items[i].label, i == index ? WsText.semiBold(10, color: WsColor.primaryDark) : WsText.medium(10, color: WsColor.textSecondary)),
                  ]),
                ),
              ),
          ],
        ),
      );

  /// Iconsax 0.0.8 place des icônes pleines (toutes les loupes, `setting_25`…) sur des points de code de marques
  /// combinantes (U+0591…, bloc hébreu) : leur avance est nulle, et `Icon`, qui CENTRE sa boîte de texte, décalait
  /// le glyphe d'une demi-icône (loupe « Explorer » active). Dans une boîte carrée alignée à
  /// gauche, le glyphe est au bon endroit dans les deux cas : avance d'1 em (identique au centrage) ou nulle.
  static Widget _icon(IconData icon, Color color) {
    final size = formatWidth(24);
    return SizedBox(
      width: size,
      height: size,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          String.fromCharCode(icon.codePoint),
          // Style du glyphe (mêmes réglages qu'`Icon`), pas un style de texte : hors jetons WsText.
          style: TextStyle(inherit: false, fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: size, height: 1, leadingDistribution: TextLeadingDistribution.even, color: color),
        ),
      ),
    );
  }

  /// Le libellé ne compte que pour UNE ligne dans la colonne centrée : un libellé sur deux lignes
  /// (« Évènements & promos » du pro, p-083) déborde vers le bas au lieu de remonter son icône, et reste centré.
  static Widget _label(String text, TextStyle style) => SizedBox(
        width: double.infinity,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
          Text(' ', style: style), // hauteur d'une ligne
          Positioned(
            top: 0, left: 0, right: 0,
            child: text.contains(' ')
                ? Text(text, style: style, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis)
                // Un mot seul (« Établissement ») ne passe pas à la ligne : il rétrécit pour tenir dans sa case.
                : FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: style, maxLines: 1)),
          ),
        ]),
      );
}
