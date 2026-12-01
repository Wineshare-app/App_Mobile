import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/post_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';
import 'ws_expandable_text.dart';
import 'ws_rating_row.dart';

/// Carte de l'onglet Dégustations (Figma 477:4462 « Cards / Degustation V2 ») :
/// établissement + « 3/5 ★★★☆☆ », ville, description 2 lignes + « Lire plus… ».
class WsTastingCard extends StatelessWidget {
  final PostModel post;
  final String readMoreLabel;
  final VoidCallback? onTap;
  const WsTastingCard({super.key, required this.post, required this.readMoreLabel, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(formatWidth(WsDimens.tastingPadding)),
          decoration: BoxDecoration(
            color: WsColor.postSurface,
            border: Border.all(color: WsColor.formCardBorder),
            borderRadius: BorderRadius.circular(r(WsDimens.profileRadius)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(post.establishment.name, style: WsText.tastingPlace, maxLines: 1, overflow: TextOverflow.ellipsis)),
              WsRatingRow(value: post.rating, starSize: WsDimens.tastingStar, starGap: WsDimens.tastingStarGap, valueStyle: WsText.tastingCity),
            ]),
            if (post.establishment.city.isNotEmpty) Text(post.establishment.city, style: WsText.tastingCity, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (post.description.trim().isNotEmpty) ...[
              sh(WsDimens.statInnerGap),
              WsExpandableText(post.description, style: WsText.tastingBody, linkStyle: WsText.tastingBody.copyWith(fontWeight: FontWeight.w500), readMoreLabel: readMoreLabel),
            ],
          ]),
        ),
      );
}
