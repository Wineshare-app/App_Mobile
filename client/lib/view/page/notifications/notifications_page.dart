import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/notification_provider.dart';
import 'package:wineshare/util/network_actions.dart';
import 'package:wineshare/util/notification_route.dart';
import 'package:wineshare/view/widget/network_user_row.dart';
import 'package:wineshare/view/widget/pill_action.dart';

/// Notifications internes (p-010 liste, p-011 suppression par glissement, p-012 état vide). Route racine, connecté
/// uniquement. Coquille de `WsNotificationsView` (commun) : fournisseurs, navigation par liste blanche et boutons
/// d'amitié viennent d'ici. L'ouvrir marque tout comme lu : la pastille de la cloche retombe à zéro.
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
        errorMessage: 'app.feed.error-message'.tr(),
        retry: 'app.feed.retry'.tr(),
        ageNow: '$_k.time.now'.tr(),
        ageMinutes: (m) => '$_k.time.minutes'.tr(args: ['$m']),
        ageHours: (h) => '$_k.time.hours'.tr(args: ['$h']),
        ageDays: (d) => '$_k.time.days'.tr(args: ['$d']),
        excerpt: (text) => '$_k.excerpt'.tr(args: [text]),
      ),
      onBack: () => context.router.pop(),
      onRetry: () => ref.invalidate(notificationsProvider),
      onTap: (n) {
        final route = resolveNotificationRoute(n.route, type: n.type);
        if (route != null) context.router.root.push(route);
      },
      onMarkRead: (ids) async {
        if (me != null) await repo.markRead(me, ids);
      },
      onDelete: (n) async {
        if (me != null) await repo.delete(me, n.id);
      },
      onDeleteFailed: () => EasyLoading.showError('$_k.delete-failed'.tr()),
      footerBuilder: (n, remove) => n.isFriendRequest && n.actorId != null ? _FriendRequestActions(actorId: n.actorId!, remove: remove) : null,
    );
  }
}

/// Accepter / Refuser d'une demande d'ami (p-010) : la carte part une fois la relation réglée (ou déjà disparue).
class _FriendRequestActions extends ConsumerWidget {
  final String actorId;
  final Future<void> Function() remove;
  const _FriendRequestActions({required this.actorId, required this.remove});

  Future<void> _answer(WidgetRef ref, Future<bool> Function(WidgetRef, String) action) async {
    if (await action(ref, actorId)) await remove();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Pendant l'action sur cette relation, ses boutons sont désactivés (même règle que `NetworkUserRow`).
    final busy = ref.watch(networkBusyProvider.select((s) => s.contains(actorId)));
    return IgnorePointer(
      ignoring: busy,
      child: Opacity(
        opacity: busy ? 0.5 : 1,
        child: Row(children: [
          PillAction(label: 'app.messages.network.accept'.tr(), filled: true, onTap: () => _answer(ref, NetworkActions.accept)),
          sw(NetworkDimens.actionGap),
          PillAction(label: 'app.messages.network.decline'.tr(), onTap: () => _answer(ref, NetworkActions.decline)),
        ]),
      ),
    );
  }
}
