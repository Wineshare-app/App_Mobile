import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/app_notification.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import 'ws_avatar.dart';
import 'ws_notifications_labels.dart';

/// Carte p-010 : avatar, nom, ancienneté, phrase et chevron, puis au besoin l'extrait en bulle et [footer]
/// (ex. Accepter / Refuser d'une demande d'ami, propre à l'app).
class WsNotificationCard extends StatelessWidget {
  final AppNotification notification;
  final WsNotificationsLabels labels;
  final VoidCallback onTap;
  final Widget? footer;
  const WsNotificationCard({super.key, required this.notification, required this.labels, required this.onTap, this.footer});

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final excerpt = n.excerpt;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.notifHPadding), vertical: formatHeight(WsDimens.notifRowVertical)),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: WsColor.border))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          WsAvatar(url: n.avatarUrl, size: WsDimens.notifAvatar),
          sw(WsDimens.notifAvatarGap),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(n.title, style: WsText.postName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                sw(WsDimens.notifTimeGap),
                Text(labels.age(n.sendAt), style: WsText.bodySecondary),
              ]),
              sh(WsDimens.notifTextGap),
              Row(children: [
                Expanded(child: Text(n.body, style: WsText.regular(14, color: WsColor.textSecondary))),
                Icon(WsGlyphs.chevronRight, size: formatWidth(WsDimens.notifChevron), color: WsColor.textMuted),
              ]),
              if (excerpt != null && excerpt.isNotEmpty) ...[
                sh(WsDimens.notifBlockGap),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.notifBubbleHPadding), vertical: formatHeight(WsDimens.notifBubbleVPadding)),
                  decoration: BoxDecoration(color: WsColor.postSurface, borderRadius: BorderRadius.circular(r(WsDimens.notifBubbleRadius))),
                  child: Text(labels.excerpt(excerpt), style: WsText.body),
                ),
              ],
              if (footer != null) ...[
                sh(WsDimens.notifBlockGap),
                footer!,
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
