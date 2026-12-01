import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/provider/notification_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/require_login.dart';

/// Cloche de l'accueil (p-013) : ouvre la liste des notifications (l'invité voit le mur « Connectez-vous »),
/// avec une pastille rouge du nombre de non lues (rendu dans commun, `WsNotificationBell`).
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WsNotificationBell(
        unread: ref.watch(unreadCountProvider),
        tooltip: 'app.notifications.title'.tr(),
        moreLabel: 'app.notifications.badge-more'.tr(),
        onPressed: () async {
          if (await requireLogin(context) && context.mounted) context.router.root.push(const NotificationsRoute());
        },
      );
}
