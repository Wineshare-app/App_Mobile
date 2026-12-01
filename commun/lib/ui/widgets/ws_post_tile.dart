import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/post_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';

/// Cellule de la grille Publications (Figma 477:4366) : image cover sans radius, overlay play 38 sur une vidéo.
class WsPostTile extends StatelessWidget {
  final PostModel post;
  final VoidCallback? onTap;
  const WsPostTile({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    final media = post.media.isEmpty ? null : post.media.first;
    final url = media?.previewUrl;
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
      ]),
    );
  }
}
