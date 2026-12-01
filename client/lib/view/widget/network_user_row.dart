import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// Cotes de « Mon réseau » propres à cet écran. Relevées sur p-072 à p-075 (frame 375).
abstract final class NetworkDimens {
  static const double avatar = 44;
  static const double rowVertical = 12;
  static const double rowGap = 12;
  static const double pillHeight = 38;
  static const double pillInset = 3;
  static const double pillSegmentPadding = 26;
  static const double actionHeight = 34;
  static const double actionPadding = 16;
  static const double actionGap = 8;
}

/// Ligne d'utilisateur de p-072 à p-077 : avatar, nom, sous-titre, geste à droite (⋯, Ajouter, case…),
/// et au besoin des boutons sous le nom (Accepter / Refuser, style p-010). Tap sur l'identité → profil (ou [onTap]).
/// Tous les gestes de la ligne sont désactivés tant qu'une action la concerne (`networkBusyProvider`).
class NetworkUserRow extends ConsumerWidget {
  final String uid;

  /// Profil déjà connu (résultat de recherche) ; sinon écouté par `networkProfileProvider`.
  final PublicProfile? profile;

  /// Sinon « @pseudo », suivi des amis en commun si [showMutual].
  final String? subtitle;
  final bool showMutual;
  final Widget? trailing;
  final Widget? bottom;

  /// Tap sur l'identité ; par défaut, le profil public.
  final VoidCallback? onTap;

  const NetworkUserRow({super.key, required this.uid, this.profile, this.subtitle, this.showMutual = false, this.trailing, this.bottom, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `valueOrNull` : `value` relance l'erreur sans valeur précédente (Riverpod 2.6) ; la ligne se dégrade.
    final p = profile ?? ref.watch(networkProfileProvider(uid)).valueOrNull;
    final name = (p?.displayName.isNotEmpty ?? false) ? p!.displayName : 'app.messages.unknown-user'.tr();
    final mutual = showMutual ? ref.watch(mutualFriendsProvider(uid)).valueOrNull ?? 0 : 0;
    final busy = ref.watch(networkBusyProvider.select((s) => s.contains(uid)));
    Widget gestures(Widget child) => IgnorePointer(ignoring: busy, child: Opacity(opacity: busy ? 0.5 : 1, child: child));
    final sub = subtitle ??
        [
          if (p?.pseudo?.isNotEmpty ?? false) '@${p!.pseudo}',
          if (mutual > 0) 'app.messages.network.mutual'.plural(mutual),
        ].join(' · ');
    return Container(
      padding: EdgeInsets.symmetric(vertical: formatHeight(NetworkDimens.rowVertical)),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: WsColor.border))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap ?? () => context.router.root.push(UserProfileRoute(uid: uid)),
              child: Row(children: [
                WsAvatar(url: p?.avatarUrl, size: NetworkDimens.avatar),
                sw(NetworkDimens.rowGap),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: WsText.postName, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (sub.isNotEmpty) ...[sh(2), Text(sub, style: WsText.postMeta, maxLines: 1, overflow: TextOverflow.ellipsis)],
                  ]),
                ),
              ]),
            ),
          ),
          if (trailing != null) ...[sw(NetworkDimens.actionGap), gestures(trailing!)],
        ]),
        if (bottom != null) ...[
          sh(NetworkDimens.actionGap),
          Padding(padding: EdgeInsets.only(left: formatWidth(NetworkDimens.avatar + NetworkDimens.rowGap)), child: gestures(bottom!)),
        ],
      ]),
    );
  }
}
