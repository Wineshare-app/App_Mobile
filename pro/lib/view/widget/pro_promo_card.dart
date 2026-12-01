import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/view/widget/pro_event_card.dart';

/// Carte d'une promotion de l'établissement (p-088) : badge rouge (« 2+1 », « -30% ») posé sur
/// l'image, titre, chip de statut **dérivée des dates**, ligne de validité, puis les deux mêmes
/// liens que la carte évènement.
///
/// **Pas de menu « ⋯ »** (il est dessiné en haut à gauche de l'image sur p-088, jamais ouvert) :
/// même raison que sur `ProEventCard`.
///
/// `now` est injectable pour que le test de la chip ne dépende pas de la date du jour.
class ProPromoCard extends StatelessWidget {
  final ProPromotion promo;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final DateTime? now;

  const ProPromoCard({super.key, required this.promo, required this.onEdit, required this.onDelete, this.now});

  @override
  Widget build(BuildContext context) {
    final until = promo.validUntil;
    return Container(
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
            child: promo.image == null
                ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(Iconsax.ticket_discount, color: WsColor.textMuted))
                : CachedNetworkImage(
                    imageUrl: promo.image!,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted),
                  ),
          ),
          // Vide tant qu'aucun `discountType` n'est enregistré : c'est le cas des 3 documents du
          // seed, qui ne portent qu'un `badge` déjà formaté que le modèle pro ne relit pas.
          if (promo.badge.isNotEmpty)
            Positioned(
              top: formatHeight(WsDimens.eventBadgeInset),
              right: formatWidth(WsDimens.eventBadgeInset),
              child: _badge(promo.badge),
            ),
        ]),
        Padding(
          padding: EdgeInsets.all(formatWidth(WsDimens.eventCardPadding)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(promo.title, style: WsText.eventTitle, maxLines: 2, overflow: TextOverflow.ellipsis)),
              sw(WsDimens.estBlockGap),
              _StatusChip(status: promo.status(now ?? DateTime.now())),
            ]),
            sh(WsDimens.eventCardRowGap),
            Row(children: [
              Icon(WsGlyphs.clock, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.postDescription),
              sw(WsDimens.estMetaGap),
              Expanded(
                child: Text(
                  until == null ? '' : _validity(until),
                  style: WsText.eventMeta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
            sh(WsDimens.eventCardRowGap),
            // Alignés à gauche sur p-088, contrairement à la carte évènement où ils partagent la
            // ligne du compteur d'inscrits.
            ProCardLinks(onEdit: onEdit, onDelete: onDelete),
          ]),
        ),
      ]),
    );
  }

  /// Pastille rouge « -30% » / « 10 € » / « 2+1 ».
  /// `estPartnerBadgeHeight` (23) est la seule pastille MESURÉE posée sur
  /// une image de carte ; la pastille de p-088 paraît plus grande.
  Widget _badge(String label) => Container(
        height: formatHeight(WsDimens.estPartnerBadgeHeight),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.promoBadgePadding)),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: WsColor.badgeRed, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        // taille du texte de la pastille (13).
        child: Text(label, style: WsText.semiBold(13, color: WsColor.white)),
      );
}

/// « Jusqu'au 30 juin ». Chaîne JUMELLE mais distincte de `ProPromotion.validityLabel`
/// (« Valable jusqu'au 30 juin »), qui est dénormalisée EN BASE pour l'app client : chacune est
/// la formulation de sa propre maquette, on n'affiche pas l'une à la place de l'autre.
String _validity(DateTime d) => 'app.events.promo.validity'.tr(namedArgs: {
      'day': d.day == 1 ? '1er' : '${d.day}',
      'month': 'date.month-index.${d.month}'.tr(),
    });

/// « Programmée » (jaune) / « Active » (verte) — et « Expirée » (grise), que la maquette ne
/// dessine pas : les 3 promotions du seed sont déjà passées, les afficher « Active » mentirait.
class _StatusChip extends StatelessWidget {
  final PromoStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, key) = switch (status) {
      PromoStatus.scheduled => (WsColor.vipLight, WsColor.badgeGold, 'scheduled'),
      PromoStatus.active => (WsColor.evChipBg, WsColor.primaryFeed, 'active'),
      PromoStatus.expired => (WsColor.surfaceMuted, WsColor.textSecondary, 'expired'),
    };
    return Container(
      height: formatHeight(WsDimens.eventCategoryTag),
      padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estChipPadding)),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
      // taille du texte de la chip (11).
      child: Center(
        widthFactor: 1,
        child: Text('app.events.promo.status.$key'.tr(), style: WsText.semiBold(11, color: fg), maxLines: 1),
      ),
    );
  }
}
