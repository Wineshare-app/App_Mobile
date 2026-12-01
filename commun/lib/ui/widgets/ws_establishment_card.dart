import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/establishment_model.dart';
import '../../utils/geo.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

class WsEstablishmentCardLabels {
  final String noneTitle, noneSubtitle, select, change, detectedNearby;
  const WsEstablishmentCardLabels({required this.noneTitle, required this.noneSubtitle, required this.select, required this.change, required this.detectedNearby});
}

/// Carte « Établissement » (Figma 477:6047 aucun / 477:6117 détecté) : tap = sélectionner / changer.
class WsEstablishmentCard extends StatelessWidget {
  final EstablishmentModel? establishment;
  final double? distanceMeters;
  final WsEstablishmentCardLabels labels;
  final VoidCallback onTap;
  const WsEstablishmentCard({super.key, this.establishment, this.distanceMeters, required this.labels, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final e = establishment;
    final selected = e != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: formatHeight(WsDimens.formCardHeight),
        padding: EdgeInsets.all(formatWidth(WsDimens.formCardPadding)),
        decoration: BoxDecoration(
          color: selected ? WsColor.formCardSelectedBg : WsColor.formCardBg,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: selected ? WsColor.primaryFeed : WsColor.formCardBorder, width: selected ? 1 : .5),
        ),
        child: Row(children: [
          if (selected) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
              child: SizedBox(
                width: formatWidth(WsDimens.formThumb), height: formatWidth(WsDimens.formThumb),
                child: e.thumbnailUrl == null
                    ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(Iconsax.shop, color: WsColor.textMuted))
                    : CachedNetworkImage(imageUrl: e.thumbnailUrl!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
              ),
            ),
            sw(12),
          ],
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(selected ? e.name : labels.noneTitle, style: WsText.formCardTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              sh(selected ? 5 : 0),
              if (!selected)
                Text(labels.noneSubtitle, style: WsText.formSubtitle, maxLines: 1, overflow: TextOverflow.ellipsis)
              else if (distanceMeters != null)
                Row(children: [
                  Icon(WsGlyphs.location, size: formatWidth(12), color: WsColor.formSubtitle),
                  sw(4),
                  Flexible(child: Text('${labels.detectedNearby} · ${formatDistance(distanceMeters!)}', style: WsText.formSubtitle, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ])
              else if (e.city.isNotEmpty)
                Text(e.city, style: WsText.formSubtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          sw(8),
          Text(selected ? labels.change : labels.select, style: WsText.formLink),
        ]),
      ),
    );
  }
}
