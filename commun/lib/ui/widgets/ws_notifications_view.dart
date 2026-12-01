import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/app_notification.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import 'ws_empty_state.dart';
import 'ws_notification_card.dart';
import 'ws_notifications_labels.dart';
import 'ws_page_header.dart';

/// Page du fil de notifications (p-010 liste, p-011 suppression par glissement, p-012 état vide). Reçoit les
/// données et les actions : ni fournisseur Riverpod ni routeur ici, l'app les branche. Seul [AsyncValue] (type
/// valeur de Riverpod) sert à porter chargement / erreur / liste.
///
/// Ouvrir la page marque tout comme lu : [onMarkRead] reçoit, à chaque émission, les non lues jamais tentées
/// (une écriture refusée annule le cache local et réémet la liste non lue : sans cette mémoire, on la réécrirait
/// sans fin). Une carte glissée ou retirée par [footerBuilder] quitte l'arbre tout de suite, sans attendre le
/// flux ; si [onDelete] lève, elle revient et [onDeleteFailed] prévient l'utilisateur.
class WsNotificationsView extends StatefulWidget {
  final AsyncValue<List<AppNotification>> notifications;
  final WsNotificationsLabels labels;
  final VoidCallback onBack, onRetry, onDeleteFailed;
  final void Function(AppNotification notification) onTap;
  final Future<void> Function(List<String> ids) onMarkRead;
  final Future<void> Function(AppNotification notification) onDelete;

  /// Pied de carte propre à l'app (ex. Accepter / Refuser), `null` = aucun. `remove` retire la carte comme un glissement.
  final Widget? Function(AppNotification notification, Future<void> Function() remove)? footerBuilder;

  const WsNotificationsView({
    super.key,
    required this.notifications,
    required this.labels,
    required this.onBack,
    required this.onRetry,
    required this.onTap,
    required this.onMarkRead,
    required this.onDelete,
    required this.onDeleteFailed,
    this.footerBuilder,
  });

  @override
  State<WsNotificationsView> createState() => _WsNotificationsViewState();
}

class _WsNotificationsViewState extends State<WsNotificationsView> {
  Set<String> _hidden = const {};
  final _marked = <String>{};

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  @override
  void didUpdateWidget(WsNotificationsView old) {
    super.didUpdateWidget(old);
    // À chaque émission du flux : celles qui arrivent page ouverte sont marquées à leur tour.
    if (!identical(old.notifications.valueOrNull, widget.notifications.valueOrNull)) _markRead();
  }

  Future<void> _markRead() async {
    final ids = [for (final n in widget.notifications.valueOrNull ?? const <AppNotification>[]) if (!n.isRead && _marked.add(n.id)) n.id];
    if (ids.isEmpty) return;
    try {
      await widget.onMarkRead(ids);
    } catch (e) {
      debugPrint('notifications : marquage lu impossible ($e)');
    }
  }

  Future<void> _remove(AppNotification n) async {
    if (!mounted) return;
    setState(() => _hidden = {..._hidden, n.id});
    try {
      await widget.onDelete(n);
    } catch (e) {
      debugPrint('notifications : suppression de ${n.id} impossible ($e)');
      if (!mounted) return;
      setState(() => _hidden = {..._hidden}..remove(n.id));
      widget.onDeleteFailed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.labels;
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.notifHeaderInset)),
            child: WsPageHeader(title: l.title, centerTitle: false, onBack: widget.onBack),
          ),
          Expanded(
            child: widget.notifications.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => WsEmptyState(icon: Iconsax.warning_2, title: l.errorTitle, message: l.errorMessage, actionLabel: l.retry, onAction: widget.onRetry),
              data: (all) {
                final items = [for (final n in all) if (!_hidden.contains(n.id)) n];
                if (items.isEmpty) return WsEmptyState(icon: WsGlyphs.notification, title: l.emptyTitle, message: l.emptyMessage);
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final n = items[i];
                    return Dismissible(
                      key: ValueKey(n.id),
                      direction: DismissDirection.endToStart,
                      background: const _TrashBackground(),
                      onDismissed: (_) => _remove(n),
                      child: WsNotificationCard(
                        notification: n,
                        labels: l,
                        onTap: () => widget.onTap(n),
                        footer: widget.footerBuilder?.call(n, () => _remove(n)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// Fond révélé par le glissement vers la gauche (p-011) : bouton rouge à la corbeille, au bord droit.
class _TrashBackground extends StatelessWidget {
  const _TrashBackground();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: formatWidth(WsDimens.notifHPadding)),
          child: Container(
            width: formatWidth(WsDimens.notifTrashSize),
            height: formatWidth(WsDimens.notifTrashSize),
            decoration: BoxDecoration(color: WsColor.danger, borderRadius: BorderRadius.circular(r(WsDimens.notifTrashRadius))),
            child: Icon(WsGlyphs.trash, size: formatWidth(WsDimens.notifTrashIcon), color: WsColor.white),
          ),
        ),
      );
}
