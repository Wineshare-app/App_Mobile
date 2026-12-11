import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/post_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

/// Cellule de la grille Publications (Figma 477:4366) : image cover sans radius, overlay play 38 sur une vidéo, et un
/// bandeau dégradé en bas avec le vin dégusté et le lieu (quand l'un des deux existe) — même logique de lieu que
/// WsPostCard, condensée pour la vignette.
class WsPostTile extends StatelessWidget {
  final PostModel post;
  final VoidCallback? onTap;
  final String homeLabel;
  const WsPostTile({super.key, required this.post, this.onTap, this.homeLabel = 'À la maison'});

  /// « 🏠 À la maison », le nom du lieu, ou `null` (publication sans lieu).
  String? get _place {
    if (post.isAtHome) return '🏠 $homeLabel';
    final name = post.establishment.name.trim();
    return name.isEmpty ? null : name;
  }

  @override
  Widget build(BuildContext context) {
    final media = post.media.isEmpty ? null : post.media.first;
    final url = media?.previewUrl;
    final wine = (post.wineName ?? '').trim();
    final place = _place;
    return GestureDetector(
      onTap: onTap,
      child: Stack(fit: StackFit.expand, children: [
        if (url != null && url.isNotEmpty)
          CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, placeholder: (_, _) => const ColoredBox(color: WsColor.surfaceMuted), errorWidget: (_, _, _) => const ColoredBox(color: WsColor.black))
        else
          const ColoredBox(color: WsColor.black),
        if (media?.type == PostMediaType.video)
          Center(
            child: Container(
              width: formatWidth(WsDimens.playOverlay), height: formatWidth(WsDimens.playOverlay),
              decoration: const BoxDecoration(color: WsColor.playBg, shape: BoxShape.circle),
              child: Icon(Iconsax.play5, size: formatWidth(WsDimens.playOverlay / 2), color: WsColor.navy),
            ),
          ),
        if (wine.isNotEmpty || place != null)
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(formatWidth(8), formatHeight(18), formatWidth(8), formatHeight(6)),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xCC000000)]),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (wine.isNotEmpty) Text(wine, style: WsText.postTileWine, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (place != null) Text(place, style: WsText.postTilePlace, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
      ]),
    );
  }
}
