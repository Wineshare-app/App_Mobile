import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/post_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';
import 'ws_avatar.dart';
import 'ws_expandable_text.dart';
import 'ws_star_rating.dart';

/// Carte « Avis » de la fiche établissement (Figma 477:8817 / 477:9084, 333 × 96, padding 13).
/// L'avis EST la publication faite sur place : auteur, note et description du post.
class WsReviewCard extends StatelessWidget {
  final PostModel post;
  final String readMoreLabel;
  final VoidCallback? onAuthorTap;
  const WsReviewCard({super.key, required this.post, required this.readMoreLabel, this.onAuthorTap});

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
            Flexible(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAuthorTap,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  WsAvatar(url: post.author.avatarUrl, size: WsDimens.reviewAvatar),
                  sw(WsDimens.reviewNameGap),
                  Flexible(child: Text(post.author.displayName, style: WsText.reviewName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
              ),
            ),
            const Spacer(),
            Text('${post.reviewRating.round()}/5', style: WsText.ratingValue),
            sw(WsDimens.reviewStarGap),
            WsStarRating(value: post.reviewRating, size: WsDimens.reviewStar, gap: WsDimens.reviewStarGap),
          ]),
          if (post.description.isNotEmpty) ...[
            sh(WsDimens.reviewBodyGap),
            WsExpandableText(post.description, style: WsText.reviewBody, linkStyle: WsText.estReadMore, readMoreLabel: readMoreLabel, maxLines: 2),
          ],
        ]),
      );
}
