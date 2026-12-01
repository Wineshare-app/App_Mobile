import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/post_model.dart';
import '../../utils/relative_time.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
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
  const WsPostCard({super.key, required this.post, required this.liked, required this.readMoreLabel, required this.goLabel, this.onLike, this.onComment, this.onShare, this.onGo, this.onMore, this.onMediaTap, this.onAuthorTap, this.onEstablishmentTap});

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
                      Text(post.author.displayName, style: WsText.postName, maxLines: 1, overflow: TextOverflow.ellipsis),
                      sh(2),
                      Row(children: [
                        // Détecteur imbriqué : sans lui, le nom du lieu (stylé en lien) ouvrirait `onAuthorTap`.
                        Flexible(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onEstablishmentTap,
                            child: Text(post.establishment.name, style: WsText.postPlace, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        if (post.establishment.city.isNotEmpty) ...[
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
            child: SizedBox(
              height: formatHeight(WsDimens.postMediaHeight),
              width: double.infinity,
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
            ),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.postBodyPadding), vertical: formatHeight(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _Counter(asset: liked ? WsIcons.heartFilled : WsIcons.heart, label: '${post.likeCount}', style: WsText.postLikeCount, onTap: onLike),
              sw(16),
              _Counter(asset: WsIcons.comment, label: '${post.replyCount}', onTap: onComment),
              sw(16),
              Expanded(child: _Counter(asset: WsIcons.share, label: '${post.shareCount}', onTap: onShare)),
              Flexible(child: _Counter(asset: WsIcons.go, label: goLabel, style: WsText.postAction, onTap: onGo)),
            ]),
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
  final String label;
  final TextStyle? style;
  final VoidCallback? onTap;
  const _Counter({required this.asset, required this.label, this.style, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: formatHeight(4)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            WsSvgIcon(asset),
            sw(8),
            Flexible(child: Text(label, style: style ?? WsText.postCount, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ),
      );
}
