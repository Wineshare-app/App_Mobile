import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import 'ws_event_card.dart';

/// Ligne compacte de l'onglet « Mes réservations » : vignette carrée 90, titre,
/// date, lieu, puis pastille de catégorie. Hauteur plancher 106 (8 + 90 + 8).
class WsEventRow extends StatelessWidget {
  final EventModel event;
  final String dateLabel;
  final String categoryLabel;
  final VoidCallback? onTap;
  const WsEventRow({super.key, required this.event, required this.dateLabel, required this.categoryLabel, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: formatHeight(WsDimens.evRow)),
          padding: EdgeInsets.all(formatWidth(WsDimens.evRowPadding)),
          decoration: BoxDecoration(
            color: WsColor.postSurface,
            borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
            border: Border.all(color: WsColor.evCardBorder),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
              child: SizedBox(
                width: formatWidth(WsDimens.evRowThumb),
                height: formatWidth(WsDimens.evRowThumb),
                child: event.image == null
                    ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.calendar, color: WsColor.textMuted))
                    : CachedNetworkImage(imageUrl: event.image!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
              ),
            ),
            sw(WsDimens.evRowTextGap),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(event.title, style: WsText.evRowTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                sh(WsDimens.evRowTitleGap),
                _meta(WsGlyphs.calendar, dateLabel),
                sh(WsDimens.evRowMetaGap),
                _meta(WsGlyphs.location, event.venueShort),
                sh(WsDimens.evRowTagGap),
                WsEventTag(label: categoryLabel, height: WsDimens.evTagHeight),
              ]),
            ),
          ]),
        ),
      );

  Widget _meta(IconData icon, String label) => Row(children: [
        Icon(icon, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.formSubtitle),
        sw(WsDimens.estHeaderStarGap),
        Expanded(child: Text(label, style: WsText.evRowMeta, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]);
}
