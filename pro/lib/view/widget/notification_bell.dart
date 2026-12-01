import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/provider/notification_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';

/// Cloche de l'en-tête de l'onglet Établissement : ouvre le fil des notifications, avec une pastille rouge du
/// nombre de non lues (rendu dans commun, `WsNotificationBell`).
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WsNotificationBell(
        unread: ref.watch(unreadCountProvider),
        tooltip: 'app.notifications.title'.tr(),
        moreLabel: 'app.notifications.badge-more'.tr(),
        color: WsColor.primaryFeed, // comme les icônes statistiques et aperçu de l'en-tête
        onPressed: () => context.router.root.push(const NotificationsRoute()),
      );
}
