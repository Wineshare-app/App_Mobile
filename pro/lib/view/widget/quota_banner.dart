import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/util/quota.dart';

/// Bandeau jaune de la limite gratuite, sous la liste (p-083 et p-088).
///
/// **Libellé corrigé.** La maquette p-083 écrit, dans le bandeau des ÉVÈNEMENTS, « pour créer
/// autant de promotion que vous souhaitez » : c'est un copier-coller du bandeau des promotions.
/// Chacun des deux annonce désormais ce qu'il limite ; une coquille de maquette ne se fige pas
/// dans le code.
///
/// Même habillage que le bandeau « Réservé aux membres » du client (`eventMemberBg` /
/// `eventMemberBorder`, couronne `WsGlyphs.crown` en `badgeGold`), mais **pas de hauteur
/// fixe** : le texte fait trois lignes sur la maquette et se casse selon la langue.
class QuotaBanner extends StatelessWidget {
  /// Texte avant « compte Premium ».
  final String before;

  /// Texte après.
  final String after;

  const QuotaBanner({super.key, required this.before, required this.after});

  /// « Création d'évènement limitée à 3. Illimitée avec un **compte Premium**. »
  factory QuotaBanner.events({Key? key}) => QuotaBanner(
    key: key,
    before: 'app.events.quota.events.before'.tr(),
    after: 'app.events.quota.events.after'.tr(),
  );

  /// « Création de promotion limitée à 3. Illimitée avec un **compte Premium**. »
  factory QuotaBanner.promotions({Key? key}) => QuotaBanner(
    key: key,
    before: 'app.events.quota.promotions.before'.tr(),
    after: 'app.events.quota.promotions.after'.tr(),
  );

  /// « Affichage limité à 5 vins. Carte illimitée avec un **compte Premium**. » (p-080), posé au-dessus
  /// du premier vin masqué côté client.
  factory QuotaBanner.wines({Key? key}) => QuotaBanner(
    key: key,
    before: 'app.wines.quota.before'.tr(args: ['$kFreeWineDisplay']),
    after: 'app.wines.quota.after'.tr(),
  );

  /// « Statistiques complètes (toutes les interactions et l’activité) réservées à un **compte Premium**. », à la place de la tuile Toutes les interactions et de la carte « Activité » d'un compte gratuit.
  factory QuotaBanner.stats({Key? key}) => QuotaBanner(
    key: key,
    before: 'app.stats.quota.before'.tr(),
    after: 'app.stats.quota.after'.tr(),
  );

  /// « Choix des tags réservé à un **compte Premium**. », à la place
  /// des chips et du « + » de la fiche d'un compte gratuit.
  factory QuotaBanner.tags({Key? key}) => QuotaBanner(
    key: key,
    before: 'app.establishment.tags-quota.before'.tr(),
    after: 'app.establishment.tags-quota.after'.tr(),
  );

  /// Information seule : l'abonnement se souscrit sur le site, l'app n'y renvoie pas (ni lien, ni prix).
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: formatWidth(WsDimens.eventMemberPadding),
      // padding vertical du bandeau : `estTagGap` (12).
      vertical: formatHeight(WsDimens.estTagGap),
    ),
    decoration: BoxDecoration(
      color: WsColor.eventMemberBg,
      borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
      border: Border.all(color: WsColor.eventMemberBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          WsGlyphs.crown,
          size: formatWidth(WsDimens.eventMemberIcon),
          color: WsColor.badgeGold,
        ),
        sw(WsDimens.eventMemberIconGap),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: before),
                TextSpan(
                  text: 'app.events.quota.premium'.tr(),
                  style: _premium,
                ),
                TextSpan(text: after),
              ],
            ),
            // taille du texte du bandeau (12) : aucune mesure possible.
            style: WsText.regular(12, color: WsColor.navy),
          ),
        ),
      ],
    ),
  );
}

/// « compte Premium » : même doré que la couronne, en gras.
TextStyle get _premium => WsText.bold(12, color: WsColor.badgeGold);
