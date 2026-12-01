import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/network_actions.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/view/page/report/report_page.dart';
import 'package:wineshare/view/widget/network_user_row.dart';
import 'package:wineshare/view/widget/pill_action.dart';

const _k = 'app.messages.network';
EdgeInsets get _hPad => EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

/// « Amis », champ vide (p-072) : amis, les plus récents en tête ; ⋯ à droite.
class FriendsList extends ConsumerWidget {
  const FriendsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myUidProvider) ?? '';
    return ref.watch(friendsProvider).when(
          loading: () => const _Loading(),
          error: (_, _) => const _LoadError(),
          data: (friends) => friends.isEmpty
              ? WsEmptyState(icon: Iconsax.people, title: '$_k.empty-friends.title'.tr(), message: '$_k.empty-friends.message'.tr())
              : ListView(padding: _hPad, children: [
                  for (final f in friends) _FriendRow(key: ValueKey(f.id), uid: f.other(me)),
                ]),
        );
  }
}

/// Ligne d'ami : le prénom lu ici sert aussi aux confirmations du menu ⋯.
class _FriendRow extends ConsumerWidget {
  final String uid;
  const _FriendRow({super.key, required this.uid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(networkProfileProvider(uid)).valueOrNull;
    return NetworkUserRow(uid: uid, profile: p, trailing: FriendMenu(uid: uid, name: _shortName(p)));
  }
}

/// Prénom pour les confirmations (« Retirer Marc de votre réseau ? »), à défaut le nom affiché.
String _shortName(PublicProfile? p) => (p?.firstname.isNotEmpty ?? false) ? p!.firstname : (p?.displayName ?? '');

/// « Invitations », champ vide (p-074) : « Reçues » (Accepter / Refuser) puis « Envoyées · en attente »
/// (« Renvoyer » à partir de 24 h, ✕ avant). Une section vide est masquée.
class InvitationsList extends ConsumerWidget {
  const InvitationsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myUidProvider) ?? '';
    final received = ref.watch(receivedProvider);
    final sent = ref.watch(sentProvider);
    if (received.hasError || sent.hasError) return const _LoadError();
    if (!received.hasValue || !sent.hasValue) return const _Loading();
    if (received.requireValue.isEmpty && sent.requireValue.isEmpty) {
      return WsEmptyState(icon: Iconsax.user_add, title: '$_k.empty-invitations.title'.tr(), message: '$_k.empty-invitations.message'.tr());
    }
    String ago(DateTime? at) => at == null ? relativeTimeFr(DateTime.now()).toLowerCase() : relativeTimeFr(at).toLowerCase();
    return ListView(padding: _hPad, children: [
      if (received.requireValue.isNotEmpty) ...[
        _SectionTitle('$_k.received'.tr()),
        for (final f in received.requireValue)
          NetworkUserRow(
            key: ValueKey(f.id),
            uid: f.other(me),
            subtitle: '$_k.received-ago'.tr(args: [ago(f.sentAt)]),
            bottom: Row(children: [
              PillAction(label: '$_k.accept'.tr(), filled: true, onTap: () => NetworkActions.accept(ref, f.other(me))),
              sw(NetworkDimens.actionGap),
              PillAction(label: '$_k.decline'.tr(), onTap: () => NetworkActions.decline(ref, f.other(me))),
            ]),
          ),
      ],
      if (sent.requireValue.isNotEmpty) ...[
        _SectionTitle('$_k.sent'.tr()),
        for (final f in sent.requireValue)
          NetworkUserRow(
            key: ValueKey(f.id),
            uid: f.other(me),
            subtitle: '$_k.sent-ago'.tr(args: [ago(f.sentAt)]),
            trailing: canResend(f.sentAt)
                ? PillAction(label: '$_k.resend'.tr(), onTap: () => NetworkActions.resend(ref, f.other(me)))
                : _Tap(onTap: () => NetworkActions.unlink(ref, f.other(me)), child: Icon(WsGlyphs.close, color: WsColor.navy65, size: formatWidth(22))),
          ),
      ],
    ]);
  }
}

/// Résultats d'une recherche (p-077, p-075). En sélection multiple (onglet Invitations), une case à cocher
/// pour chaque personne sans relation ; sinon « Ajouter ».
class SearchResults extends ConsumerWidget {
  final String query;
  final bool multiSelect;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  const SearchResults({super.key, required this.query, this.multiSelect = false, this.selected = const {}, required this.onToggle});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(userSearchProvider(query)).when(
        loading: () => const _Loading(),
        error: (_, _) => _LoadError(onRetry: () => ref.invalidate(userSearchProvider(query))),
        data: (users) => users.isEmpty
            ? WsEmptyState(icon: WsGlyphs.emojiSad, title: 'app.messages.no-result.title'.tr(), message: 'app.messages.no-result.message'.tr())
            : ListView(padding: _hPad, children: [
                for (final p in users) NetworkUserRow(key: ValueKey(p.id), uid: p.id, profile: p, showMutual: true, trailing: _trailing(ref, p)),
              ]),
      );

  /// Aucun geste tant que mes relations ne sont pas chargées : un ami s'afficherait un instant « Ajouter ».
  Widget _trailing(WidgetRef ref, PublicProfile p) {
    if (ref.watch(friendshipsProvider).valueOrNull == null) return const SizedBox.shrink();
    final uid = p.id;
    return switch (ref.watch(friendStatusProvider(uid))) {
        FriendStatus.friends => multiSelect ? Text('$_k.friend'.tr(), style: WsText.postMeta) : FriendMenu(uid: uid, name: _shortName(p)),
        FriendStatus.sent => Text('$_k.pending'.tr(), style: WsText.postMeta),
        FriendStatus.received => _LinkAction(label: '$_k.accept'.tr(), onTap: () => NetworkActions.accept(ref, uid)),
        FriendStatus.none => multiSelect
            ? Checkbox(
                value: selected.contains(uid),
                onChanged: (_) => onToggle(uid),
                activeColor: WsColor.primaryFeed,
                side: const BorderSide(color: WsColor.border, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(4))),
              )
            : _LinkAction(label: '$_k.add'.tr(), onTap: () => NetworkActions.invite(ref, uid)),
      };
  }
}

enum _Menu { remove, block, report }

/// Menu flottant ⋯ d'un ami (p-072) : Retirer du réseau, Bloquer (`PostActions.block`, qui retire aussi
/// l'amitié — contrat tm-profil), Signaler (en rouge). [name] (prénom) vient de la ligne, qui le connaît déjà.
class FriendMenu extends ConsumerWidget {
  final String uid;
  final String name;
  const FriendMenu({super.key, required this.uid, required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    PopupMenuItem<_Menu> item(_Menu value, IconData icon, String label, {bool destructive = false}) {
      final color = destructive ? WsColor.actionDestructive : WsColor.navy;
      return PopupMenuItem(
        value: value,
        child: Row(children: [
          Icon(icon, color: color, size: formatWidth(22)),
          sw(12),
          Flexible(child: Text(label, style: WsText.medium(16, color: color), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      );
    }

    return PopupMenuButton<_Menu>(
      icon: const Icon(WsGlyphs.moreVertical, color: WsColor.navy65),
      color: WsColor.actionSheetBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusCard)), side: const BorderSide(color: WsColor.border)),
      onSelected: (choice) => _onSelected(context, ref, choice),
      itemBuilder: (_) => [
        item(_Menu.remove, WsGlyphs.close, '$_k.menu.remove'.tr()),
        item(_Menu.block, WsGlyphs.forbidden, '$_k.menu.block'.tr()),
        item(_Menu.report, WsGlyphs.flag, '$_k.menu.report'.tr(), destructive: true),
      ],
    );
  }

  Future<void> _onSelected(BuildContext context, WidgetRef ref, _Menu choice) async {
    switch (choice) {
      case _Menu.remove:
        await NetworkActions.remove(context, ref, uid, name);
      case _Menu.block:
        await PostActions.block(context, uid: uid, name: name);
      case _Menu.report:
        await context.router.root.push(ReportRoute(objectRef: FirebaseFirestore.instance.collection(FsCollections.users).doc(uid), kind: ReportKind.user));
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: formatHeight(16), bottom: formatHeight(4)),
        child: Text(text, style: WsText.eventSection),
      );
}

/// Lien vert « Ajouter » / « Accepter » (p-077).
class _LinkAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _LinkAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => _Tap(onTap: onTap, child: Text(label, style: WsText.semiBold(14, color: WsColor.primaryFeed)));
}

/// Zone de tap. La désactivation pendant l'action est portée par la ligne entière (`networkBusyProvider`).
class _Tap extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _Tap({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child);
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(color: WsColor.primaryFeed));
}

class _LoadError extends ConsumerWidget {
  /// Par défaut, relance le flux des relations.
  final VoidCallback? onRetry;
  const _LoadError({this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WsEmptyState(
        icon: Iconsax.warning_2,
        title: 'app.messages.load-error.title'.tr(),
        message: 'app.messages.load-error.message'.tr(),
        actionLabel: 'app.messages.retry'.tr(),
        onAction: onRetry ?? () => ref.invalidate(friendshipsProvider),
      );
}
