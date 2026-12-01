import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';

/// Avatar rond ; `badge` = pastille or avec un verre (Figma 477:5292 : 50 px + pastille 15 px en bas à droite).
class WsAvatar extends StatelessWidget {
  final String? url;
  final double size;
  final bool badge;
  const WsAvatar({super.key, this.url, this.size = WsDimens.postAvatar, this.badge = false});

  @override
  Widget build(BuildContext context) {
    final s = formatWidth(size);
    final avatar = ClipOval(
      child: SizedBox(
        width: s, height: s,
        child: url == null
            ? ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.user, size: s * .5, color: WsColor.textMuted))
            : CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover, errorWidget: (_, _, _) => ColoredBox(color: WsColor.surfaceMuted)),
      ),
    );
    if (!badge) return avatar;
    final b = formatWidth(WsDimens.postBadge);
    return SizedBox(
      width: s, height: s + 2,
      child: Stack(children: [
        avatar,
        Positioned(
          right: 0, bottom: 0,
          child: Container(
            width: b, height: b,
            decoration: BoxDecoration(color: WsColor.badgeGold, shape: BoxShape.circle, border: Border.all(color: WsColor.badgeStroke, width: .5)),
            child: Icon(WsGlyphs.glass, size: b * .5, color: WsColor.white),
          ),
        ),
      ]),
    );
  }
}
