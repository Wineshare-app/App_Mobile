import 'dart:math' show min;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/post_model.dart';
import '../../utils/relative_time.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import 'ws_avatar.dart';
import 'ws_expandable_text.dart';
import 'ws_svg_icon.dart';

/// Carte de publication (Figma 477:5289, p.13/p.16) : en-tête auteur, média 272 px, like / commentaires / partage / « S'y rendre », description, horodatage.
class WsPostCard extends StatelessWidget {
  final PostModel post;
  final bool liked;
  final String readMoreLabel;
  final String goLabel;
  final VoidCallback? onLike, onComment, onShare, onGo, onMore, onMediaTap, onAuthorTap, onEstablishmentTap;

  /// Dégustation à la maison : « 🏠 À la maison », puis (facultatif) « · Bouteille achetée chez [caviste] » ; seul le caviste est cliquable.
  final VoidCallback? onBoughtAtTap;
  final String homeLabel, boughtAtLabel;
  const WsPostCard({super.key, this.onBoughtAtTap, this.homeLabel = 'À la maison', this.boughtAtLabel = 'Bouteille achetée chez', required this.post, required this.liked, required this.readMoreLabel, required this.goLabel, this.onLike, this.onComment, this.onShare, this.onGo, this.onMore, this.onMediaTap, this.onAuthorTap, this.onEstablishmentTap});

  @override
  Widget build(BuildContext context) {
    final media = post.media.isEmpty ? null : post.media.first;
    return ColoredBox(
      color: WsColor.postSurface,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.all(formatWidth(WsDimens.postPadding)),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAuthorTap,
                child: Row(children: [
                  WsAvatar(url: post.author.avatarUrl, badge: post.author.badge != null),
                  sw(14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(post.author.feedName, style: WsText.postName, maxLines: 1, overflow: TextOverflow.ellipsis),
                      sh(2),
                      // À la maison : texte simple, sans lien ni adresse ; seul le caviste d'achat (facultatif) est cliquable.
                      if (post.isAtHome)
                        Text.rich(
                          TextSpan(style: WsText.postMeta, children: [
                            TextSpan(text: '🏠 $homeLabel'),
                            if (post.boughtAt != null && post.boughtAt!.name.trim().isNotEmpty) ...[
                              TextSpan(text: ' · $boughtAtLabel '),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic,
                                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onBoughtAtTap, child: Text(post.boughtAt!.name, style: WsText.postPlace)),
                              ),
                            ],
                          ]),
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                        )
                      // Post sans établissement ni lieu saisi : pas de ligne de lieu.
                      else if (post.establishment.name.trim().isNotEmpty || post.establishment.city.isNotEmpty)
                        Row(children: [
                          // Détecteur imbriqué : sans lui, le nom du lieu (stylé en lien) ouvrirait `onAuthorTap`.
                          if (post.establishment.name.trim().isNotEmpty)
                            Flexible(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onEstablishmentTap,
                                child: Text(post.establishment.name, style: WsText.postPlace, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          if (post.establishment.city.isNotEmpty) ...[
                            if (post.establishment.name.trim().isNotEmpty)
                              Padding(padding: EdgeInsets.symmetric(horizontal: formatWidth(2)), child: Container(width: 3, height: 3, decoration: const BoxDecoration(color: WsColor.navy65, shape: BoxShape.circle))),
                            Flexible(child: Text(post.establishment.city, style: WsText.postMeta, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          ],
                        ]),
                    ]),
                  ),
                ]),
              ),
            ),
            // Sans `onMore`, pas d'icône. Zone tactile 44 x 44 ; l'icône reste à 24 pt.
            if (onMore != null)
              IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 44, minHeight: 44), alignment: Alignment.centerRight, icon: const WsSvgIcon(WsIcons.more), onPressed: onMore),
          ]),
        ),
        if (media != null)
          GestureDetector(
            onTap: onMediaTap,
            // Hauteur naturelle du 9:16 (`postMediaAspect`), plafonnée à `postMediaMaxHeight` : au-delà, `BoxFit.cover`
            // recadre visuellement l'image sans jamais rogner la photo stockée (toujours le 9:16 complet).
            child: LayoutBuilder(builder: (context, constraints) {
              final height = min(constraints.maxWidth / WsDimens.postMediaAspect, formatHeight(WsDimens.postMediaMaxHeight));
              return SizedBox(
                width: double.infinity,
                height: height,
                child: Stack(fit: StackFit.expand, children: [
                  CachedNetworkImage(imageUrl: media.previewUrl, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
                  if (media.type == PostMediaType.video)
                    Center(
                      child: Container(
                        width: formatWidth(51), height: formatWidth(51),
                        decoration: const BoxDecoration(color: WsColor.playBg, shape: BoxShape.circle),
                        child: Icon(Iconsax.play5, color: WsColor.navy, size: formatWidth(24)),
                      ),
                    ),
                ]),
              );
            }),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.postBodyPadding), vertical: formatHeight(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _Counter(asset: liked ? WsIcons.heartFilled : WsIcons.heart, label: '${post.likeCount}', style: WsText.postLikeCount, onTap: onLike),
              sw(16),
              _Counter(asset: WsIcons.comment, label: '${post.replyCount}', onTap: onComment),
              sw(16),
              // Partage : l'icône seule, sans compteur. « S'y rendre » : l'icône seule, calée à droite (libellé en accessibilité).
              _Counter(asset: WsIcons.share, onTap: onShare),
              const Spacer(),
              Semantics(label: goLabel, button: true, child: _Counter(asset: WsIcons.go, onTap: onGo)),
            ]),
            // Vin dégusté : visible dans le fil, sous les actions.
            if ((post.wineName ?? '').trim().isNotEmpty) ...[
              sh(6),
              Row(children: [
                Icon(WsGlyphs.glass, size: formatWidth(16), color: WsColor.navy65),
                sw(6),
                Expanded(child: Text(post.wineName!.trim(), key: const ValueKey('post-wine-name'), style: WsText.postWineName, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ],
            if (post.description.isNotEmpty) ...[sh(8), WsExpandableText(post.description, readMoreLabel: readMoreLabel)],
            if (post.createdAt != null) ...[sh(8), Text(relativeTimeFr(post.createdAt!), style: WsText.postCount)],
          ]),
        ),
      ]),
    );
  }
}

class _Counter extends StatelessWidget {
  final String asset;
  final String? label;
  final TextStyle? style;
  final VoidCallback? onTap;
  const _Counter({required this.asset, this.label, this.style, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: formatHeight(4)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            WsSvgIcon(asset),
            if (label != null) ...[
              sw(8),
              Flexible(child: Text(label!, style: style ?? WsText.postCount, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ]),
        ),
      );
}
