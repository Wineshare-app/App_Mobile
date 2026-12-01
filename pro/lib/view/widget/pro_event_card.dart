import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/util/event_dates.dart';

/// Carte d'un évènement de l'établissement (p-083) : pastille de date posée sur l'image,
/// titre, « Sam. 14 juin · 19h00 », « 22 / 30 inscrits », puis les liens « Modifier » et
/// « Supprimer ».
///
/// **Pas de menu « ⋯ »** : la maquette le dessine sur l'image mais ne l'ouvre jamais, et ses
/// deux actions plausibles sont déjà les deux liens texte de la même carte.
///
/// Cotes réutilisées telles quelles du lot client (mesurées, pas inférées) : `eventCardImage`,
/// `eventCardPadding`, `eventBadgeInset`, `eventDateBadge*`, `estMetaIcon`, `evCardBorder`.
class ProEventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ProEventCard({super.key, required this.event, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final start = event.startAt;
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
            child: event.image == null
                ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.calendar, color: WsColor.textMuted))
                : CachedNetworkImage(
                    imageUrl: event.image!,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted),
                  ),
          ),
          // Un évènement sans date n'a pas de pastille : préférable à « null / NULL ».
          if (start != null)
            Positioned(
              top: formatHeight(WsDimens.eventBadgeInset),
              left: formatWidth(WsDimens.eventBadgeInset),
              child: _dateBadge(start),
            ),
        ]),
        Padding(
          padding: EdgeInsets.all(formatWidth(WsDimens.eventCardPadding)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(event.title, style: WsText.eventTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
            sh(WsDimens.eventCardRowGap),
            Row(children: [
              Icon(WsGlyphs.calendar, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.postDescription),
              sw(WsDimens.estMetaGap),
              Expanded(
                child: Text(
                  start == null ? '' : EventDates.short(start),
                  style: WsText.eventMeta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
            sh(WsDimens.eventCardRowGap),
            Row(children: [
              Icon(WsGlyphs.profile2user, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.primaryFeed),
              sw(WsDimens.estMetaGap),
              // `Expanded` et pas `Flexible` + `Spacer` : les deux ont un flex de 1, ils se partageaient
              // l'espace restant et « 22 / 30 inscrits » sortait tronqué en « 22 / 30 inscr… ».
              Expanded(
                child: Text(
                  'app.events.registered'.tr(namedArgs: {'count': '${event.registeredCount}', 'capacity': '${event.capacity}'}),
                  style: _seats,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              sw(WsDimens.estMetaGap),
              ProCardLinks(onEdit: onEdit, onDelete: onDelete),
            ]),
          ]),
        ),
      ]),
    );
  }

  /// « 14 / JUIN » : pastille blanche 39 × 40, chiffre vert.
  /// `FittedBox` obligatoire — un dépassement a été constaté sur la carte client dès que le mois
  /// est long (« SEPTEMBRE ») ou que le texte est mis à l'échelle.
  Widget _dateBadge(DateTime start) {
    final (day, month) = EventDates.badge(start);
    return Container(
      width: formatWidth(WsDimens.eventDateBadge),
      height: formatHeight(WsDimens.eventDateBadgeHeight),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.eventDateBadgeRadius))),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(day, style: WsText.eventBadgeDay),
          Text(month, style: WsText.eventBadgeMonth),
        ]),
      ),
    );
  }
}

/// « 22 / 30 inscrits » : VERT sur p-083, là où `WsText.eventSeats` (commun) est rouge —
/// la carte client compte des places qui manquent, la carte pro des inscrits qui arrivent.
TextStyle get _seats => WsText.medium(11, color: WsColor.primaryFeed);

/// Les deux liens texte communs aux deux cartes (p-083 et p-088) : « Modifier » en vert,
/// « Supprimer » en rouge. Partagé ici plutôt que dupliqué dans `pro_promo_card.dart` :
/// même paire d'actions, mêmes couleurs, seul leur alignement dans la carte change.
class ProCardLinks extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ProCardLinks({super.key, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        _link('app.events.edit'.tr(), WsColor.primaryFeed, onEdit),
        // gouttière « Modifier » → « Supprimer » : `estTagGap` (12) est la gouttière mesurée la plus proche.
        sw(WsDimens.estTagGap),
        _link('app.events.delete'.tr(), WsColor.danger, onDelete),
      ]);

  /// Le padding vertical n'est pas décoratif : sans lui la cible tactile fait la hauteur
  /// d'une ligne de 13 px.
  static Widget _link(String label, Color color, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: formatHeight(6)), // hauteur de frappe des liens
          // taille des liens (13) : aucune mesure possible.
          child: Text(label, style: WsText.semiBold(13, color: color)),
        ),
      );
}
