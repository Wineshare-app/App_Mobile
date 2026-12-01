import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';

/// Carte « Avis » de l'aperçu pro (p-096), volontairement distincte de `WsReviewCard` de commun.
///
/// La maquette pro montre des étoiles **vertes**, et `WsStarRating` n'expose aucun paramètre de
/// couleur. Le nom occupe toute la place laissée par la note (`Expanded`).
class ProReviewCard extends StatelessWidget {
  final PostModel post;
  final String readMoreLabel;
  final Widget? footer;
  const ProReviewCard({super.key, required this.post, required this.readMoreLabel, this.footer});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(formatWidth(WsDimens.reviewPadding)),
        decoration: BoxDecoration(
          color: WsColor.postSurface,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.formCardBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            WsAvatar(url: post.author.avatarUrl, size: WsDimens.reviewAvatar),
            sw(WsDimens.reviewNameGap),
            // `Expanded` et non `Flexible` + `Spacer` : les deux ont un flex de 1 et se
            // partageraient l'espace, ce qui tronque le nom au milieu d'une rangée à moitié vide.
            Expanded(
              child: Text(
                post.author.displayName,
                style: WsText.reviewName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            sw(WsDimens.reviewNameGap),
            Text('${post.reviewRating.round()}/5', style: WsText.ratingValue),
            sw(WsDimens.reviewStarGap),
            ProStars(post.reviewRating),
          ]),
          if (post.description.isNotEmpty) ...[
            sh(WsDimens.reviewBodyGap),
            WsExpandableText(
              post.description,
              readMoreLabel: readMoreLabel,
              style: WsText.bodySecondary,
              linkStyle: WsText.formLink,
            ),
          ],
          if (footer != null) ...[sh(WsDimens.reviewBodyGap), footer!],
        ]),
      );
}

/// Étoiles VERTES de p-096. `WsStarRating` de commun est figé sur l'or de la fiche client.
class ProStars extends StatelessWidget {
  final double value;
  const ProStars(this.value, {super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++) ...[
            if (i > 1) sw(WsDimens.reviewStarGap),
            Icon(
              WsGlyphs.starRoundedFilled,
              size: formatWidth(WsDimens.reviewStar),
              color: i <= value.round() ? WsColor.primaryFeed : WsColor.starEmpty,
            ),
          ],
        ],
      );
}
