import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// Cloche (p-013) avec pastille rouge du nombre de non lues, [moreLabel] (« 9+ ») au-delà de 9 (p-013 n'en
/// dessine pas, spec). Reçoit le compte et l'action : l'app lit son fournisseur et gère la navigation.
class WsNotificationBell extends StatelessWidget {
  final int unread;
  final VoidCallback onPressed;
  final String tooltip, moreLabel;

  /// Couleur de l'icône : bleu marine (p-013, le client) ; le pro l'aligne sur les autres icônes de son en-tête.
  final Color color;
  const WsNotificationBell({super.key, required this.unread, required this.onPressed, required this.tooltip, required this.moreLabel, this.color = WsColor.navy});

  @visibleForTesting
  static const badgeKey = Key('notification-badge');

  static const _maxShown = 9;

  @override
  Widget build(BuildContext context) => IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        tooltip: tooltip,
        icon: Stack(clipBehavior: Clip.none, children: [
          Icon(WsGlyphs.notification, color: color),
          if (unread > 0)
            Positioned(
              top: -WsDimens.notifBadgeOffset,
              right: -WsDimens.notifBadgeOffset,
              child: Container(
                key: badgeKey,
                constraints: BoxConstraints(minWidth: formatWidth(WsDimens.notifBadge), minHeight: formatWidth(WsDimens.notifBadge)),
                padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.notifBadgePadding)),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: WsColor.danger, borderRadius: BorderRadius.circular(r(WsDimens.notifBadge))),
                child: Text(unread > _maxShown ? moreLabel : '$unread', style: WsText.semiBold(10, color: WsColor.white)),
              ),
            ),
        ]),
        onPressed: onPressed,
      );
}
