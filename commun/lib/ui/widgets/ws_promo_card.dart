import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// Carte « Information » de la fiche établissement (Figma 477:8782, 333 × 68) : offre en cours.
/// Relevé au pixel : fond vert plein (primaryFeed), titre blanc, validité rose pâle, pastille vert clair.
/// Invité, la maquette remplace le titre de l'offre par « Créez un compte » : c'est à l'appelant
/// de passer ce libellé (`title`), le widget ne connaît pas l'état de connexion.
class WsPromoCard extends StatelessWidget {
  final String title;
  final String validityLabel;
  /// Pastille courte à droite (« -30% »). Masquée si vide.
  final String badge;
  final VoidCallback? onTap;
  const WsPromoCard({super.key, required this.title, required this.validityLabel, this.badge = '', this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.promoPadding), vertical: formatHeight(WsDimens.promoPaddingV)),
          decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: WsText.promoTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (validityLabel.isNotEmpty) ...[
                  sh(4),
                  Row(children: [
                    Icon(WsGlyphs.clock, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.estPromoValidity),
                    sw(4),
                    Flexible(child: Text(validityLabel, style: WsText.promoValidity, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                ],
              ]),
            ),
            if (badge.isNotEmpty) ...[
              sw(WsDimens.estBlockGap),
              Container(
                height: formatHeight(WsDimens.promoBadgeHeight),
                padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.promoBadgePadding)),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: WsColor.estPromoBadgeBg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
                child: Text(badge, style: WsText.promoBadge),
              ),
            ],
          ]),
        ),
      );
}
