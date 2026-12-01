import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:wineshare_pro/provider/notification_provider.dart';
import 'package:wineshare_pro/util/notification_route.dart';

/// Notifications internes (aspect du fil du client, p-010 liste, p-011 suppression par glissement, p-012 état
/// vide : le Figma pro n'en dessine aucun). Route racine, connecté uniquement. Coquille de `WsNotificationsView`
/// (commun) : fournisseurs et navigation par liste blanche viennent d'ici, sans pied de carte (pas de demande
/// d'ami côté pro). L'ouvrir marque tout comme lu : la pastille de la cloche retombe à zéro.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  static const _k = 'app.notifications';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myUidProvider);
    final repo = ref.read(notificationRepositoryProvider);
    return WsNotificationsView(
      notifications: ref.watch(notificationsProvider),
      labels: WsNotificationsLabels(
        title: '$_k.title'.tr(),
        emptyTitle: '$_k.empty-title'.tr(),
        emptyMessage: '$_k.empty-message'.tr(),
        errorTitle: '$_k.error-title'.tr(),
        errorMessage: '$_k.error-message'.tr(),
        retry: '$_k.retry'.tr(),
        ageNow: '$_k.time.now'.tr(),
        ageMinutes: (m) => '$_k.time.minutes'.tr(args: ['$m']),
        ageHours: (h) => '$_k.time.hours'.tr(args: ['$h']),
        ageDays: (d) => '$_k.time.days'.tr(args: ['$d']),
        excerpt: (text) => '$_k.excerpt'.tr(args: [text]),
      ),
      onBack: () => context.router.pop(),
      onRetry: () => ref.invalidate(notificationsProvider),
      onTap: (n) => openNotificationRoute(context, n.route),
      onMarkRead: (ids) async {
        if (me != null) await repo.markRead(me, ids);
      },
      onDelete: (n) async {
        if (me != null) await repo.delete(me, n.id);
      },
      onDeleteFailed: () => EasyLoading.showError('$_k.delete-failed'.tr()),
    );
  }
}
