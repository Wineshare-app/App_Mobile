import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/wine_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// Ligne de « La carte des vins » (Figma 477:8803 « Cards / Wine », 333 × 116).
/// Cotes relevées au pixel sur le rendu de la frame : padding 12 / 10, vignette 80 × 96 (rayon 14),
/// gap 16, nom sur 2 lignes, origine dessous, prix aligné à droite en bas.
class WsWineRow extends StatelessWidget {
  final WineModel wine;
  /// Montant formaté (« 12 € »). Masqué si `null`.
  final String? price;
  /// Unité affichée sous forme atténuée à côté du montant (« / bouteille »).
  final String? priceUnit;
  final VoidCallback? onTap;
  const WsWineRow({super.key, required this.wine, this.price, this.priceUnit, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          // Hauteur PLANCHER et non figée : un nom long ou une police agrandie faisait déborder
          // la carte (« BOTTOM OVERFLOWED »). La maquette donne 116, le contenu peut dépasser.
          constraints: BoxConstraints(minHeight: formatHeight(WsDimens.wineRow)),
          padding: EdgeInsets.all(formatWidth(WsDimens.winePadding)),
          decoration: BoxDecoration(
            color: WsColor.postSurface,
            borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
            border: Border.all(color: WsColor.formCardBorder),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
              child: SizedBox(
                width: formatWidth(WsDimens.wineThumbWidth),
                height: formatHeight(WsDimens.wineThumb),
                child: wine.image == null
                    ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.glass, color: WsColor.textMuted))
                    : CachedNetworkImage(imageUrl: wine.image!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
              ),
            ),
            sw(WsDimens.wineTextGap),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(wine.name, style: WsText.wineName, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (wine.origin.isNotEmpty) ...[
                  sh(4),
                  Text(wine.origin, style: WsText.wineOrigin, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
                if (price != null) ...[
                  sh(WsDimens.estBlockGap),
                  Align(
                    alignment: Alignment.bottomRight,
                    // Compressible : un prix long ou un texte mis à l'échelle ne doit pas faire déborder la carte.
                    child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Flexible(child: Text(price!, style: WsText.winePrice, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (priceUnit != null) ...[
                        sw(4),
                        Flexible(child: Text(priceUnit!, style: WsText.winePriceUnit, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                    ]),
                  ),
                ],
              ]),
            ),
          ]),
        ),
      );
}
