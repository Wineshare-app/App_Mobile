import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// Libellés de la carte — formatés par l'app (traductions et dates côté client).
class WsEventCardLabels {
  final String day, month, category, whereAndWhen, seats, partner;
  /// « 50 pts VIP » ; vide pour un événement gratuit.
  final String points;
  const WsEventCardLabels({
    required this.day,
    required this.month,
    required this.category,
    required this.whereAndWhen,
    required this.seats,
    required this.partner,
    this.points = '',
  });
}

/// Carte d'événement de l'onglet « Événements » (maquette PNG, cotes relevées au pixel) :
/// image 152, pastille de date 39 × 40, badge « Partenaire », titre + catégorie,
/// lieu et heure, places restantes et coût en points.
class WsEventCard extends StatelessWidget {
  final EventModel event;
  final WsEventCardLabels labels;
  final VoidCallback? onTap;
  const WsEventCard({super.key, required this.event, required this.labels, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: WsColor.postSurface,
            borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
            border: Border.all(color: WsColor.evCardBorder),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              SizedBox(
                height: formatHeight(WsDimens.eventCardImage),
                width: double.infinity,
                child: event.image == null
                    ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.calendar, color: WsColor.textMuted))
                    : CachedNetworkImage(imageUrl: event.image!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
              ),
              Positioned(top: formatHeight(WsDimens.eventBadgeInset), left: formatWidth(WsDimens.eventBadgeInset), child: _dateBadge()),
              if (event.partner)
                Positioned(top: formatHeight(WsDimens.eventBadgeInset), right: formatWidth(WsDimens.eventBadgeInset), child: WsPartnerBadge(label: labels.partner)),
            ]),
            Padding(
              padding: EdgeInsets.fromLTRB(
                formatWidth(WsDimens.eventCardPadding),
                formatHeight(WsDimens.eventCardPadding),
                formatWidth(WsDimens.eventCardPadding),
                formatHeight(WsDimens.eventCardPaddingBottom),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(event.title, style: WsText.eventTitle, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  sw(WsDimens.estBlockGap),
                  WsEventTag(label: labels.category),
                ]),
                sh(WsDimens.eventCardRowGap),
                Row(children: [
                  Icon(WsGlyphs.location, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.postDescription),
                  sw(4),
                  Expanded(child: Text(labels.whereAndWhen, style: WsText.eventMeta, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                sh(WsDimens.eventCardRowGap),
                Row(children: [
                  Icon(WsGlyphs.profile2user, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.badgeRed),
                  sw(4),
                  // Expanded, pas Flexible + Spacer : à flex égal, le libellé n'avait que la moitié de la place
                  // libre (« 20 places restan… »). La pastille reste poussée à droite.
                  Expanded(child: Text(labels.seats, style: WsText.eventSeats, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  if (labels.points.isNotEmpty) ...[sw(8), WsVipPill(label: labels.points)],
                ]),
              ]),
            ),
          ]),
        ),
      );

  /// « 14 / JUIN » posé sur l'image : pastille blanche 39 × 40, chiffre vert.
  Widget _dateBadge() => Container(
        width: formatWidth(WsDimens.eventDateBadge),
        height: formatHeight(WsDimens.eventDateBadgeHeight),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.eventDateBadgeRadius))),
        // FittedBox : les deux lignes dépassent les 40 dp de la pastille dès que le texte
        // est mis à l'échelle ; elles se réduisent au lieu de déborder.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(labels.day, style: WsText.eventBadgeDay),
            Text(labels.month, style: WsText.eventBadgeMonth),
          ]),
        ),
      );
}

/// Tag de catégorie posé dans une carte ou une ligne : plus petit que les chips de filtre
/// (23 contre 29,5) et texte d'un point de moins.
class WsEventTag extends StatelessWidget {
  final String label;
  final double? height;
  const WsEventTag({super.key, required this.label, this.height});

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(height ?? WsDimens.eventCategoryTag),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estChipPadding)),
        decoration: BoxDecoration(color: WsColor.evChipBg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Center(widthFactor: 1, child: Text(label, style: WsText.eventCategoryTag, maxLines: 1, overflow: TextOverflow.ellipsis)),
      );
}

/// Pastille « Partenaire » (carte) et « Événement partenaire » (fiche).
class WsPartnerBadge extends StatelessWidget {
  final String label;
  const WsPartnerBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(WsDimens.estPartnerBadgeHeight),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.promoBadgePadding)),
        decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(WsGlyphs.crown, size: formatWidth(12), color: WsColor.white),
          sw(4),
          Center(widthFactor: 1, child: Text(label, style: WsText.estPartnerBadge)),
        ]),
      );
}

/// Pastille dorée « 50 pts VIP ».
class WsVipPill extends StatelessWidget {
  final String label;
  const WsVipPill({super.key, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(WsDimens.eventVipPill),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.eventVipPillPadding)),
        decoration: BoxDecoration(color: WsColor.evVipPillBg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(WsGlyphs.crown, size: formatWidth(12), color: WsColor.badgeGold),
          sw(4),
          Center(widthFactor: 1, child: Text(label, style: WsText.eventVip)),
        ]),
      );
}
