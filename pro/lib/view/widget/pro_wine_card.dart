import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/util/wine_display.dart';

/// Carte d'un vin de la carte (p-080 / p-081) : mêmes cotes que `WsWineRow` de commun, mais origine avec
/// drapeau et les DEUX prix (verre · bouteille). [hidden] : au-delà de la limite gratuite, grisée.
class ProWineCard extends StatelessWidget {
  final WineEntry entry;
  final bool hidden;
  final VoidCallback? onTap;
  const ProWineCard({super.key, required this.entry, this.hidden = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final origin = originLine(entry);
    final prices = [
      if (entry.glassPrice case final v?) (formatPrice(v), 'app.wines.per-glass'.tr()),
      if (entry.bottlePrice case final v?) (formatPrice(v), 'app.wines.per-bottle'.tr()),
    ];
    return Opacity(
      opacity: hidden ? .45 : 1, // grisage de la 7e carte de p-080
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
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
                child: entry.image == null
                    ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.glass, color: WsColor.textMuted))
                    : CachedNetworkImage(imageUrl: entry.image!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
              ),
            ),
            sw(WsDimens.wineTextGap),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(entry.name, style: WsText.wineName, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (origin.isNotEmpty) ...[
                  sh(4),
                  Text(origin, style: WsText.wineOrigin, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
                if (prices.isNotEmpty) ...[
                  sh(WsDimens.estBlockGap),
                  Align(
                    alignment: Alignment.bottomRight,
                    // Réduite plutôt que coupée : à 360 dp, « … · 38 € / bouteille » perdait sa fin.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                        for (final (i, (amount, unit)) in prices.indexed) ...[
                          if (i > 0) Text(' · ', style: WsText.winePriceUnit),
                          // p-080 / p-081 : le 1er prix en grand, le 2e à la taille de l'unité, en rouge.
                          Text(amount, style: i == 0 ? WsText.winePrice : _secondPrice),
                          sw(4),
                          Text(unit, style: WsText.winePriceUnit),
                        ],
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// « 60 € » de « · 60 € / bouteille » (p-080) : taille de `winePriceUnit`, rouge de `winePrice`.
/// graisse (SemiBold).
TextStyle get _secondPrice => WsText.semiBold(10, color: WsColor.badgeRed);
