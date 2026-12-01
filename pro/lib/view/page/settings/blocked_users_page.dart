import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Copie de la page client (p.34 client, aucune maquette pro) — liste des comptes bloqués (metadata.bloquedUsers) ; « Débloquer » = arrayRemove, le stream retire la ligne.
class BlockedUsersPage extends ConsumerWidget {
  const BlockedUsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(userProvider).metadata?.bloquedUsers ?? const <String>[];
    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'package.settings.node.blocked-users.title'.tr(), onBack: () => context.router.pop()),
          Expanded(
            child: ids.isEmpty
                ? WsEmptyState(icon: WsGlyphs.user, title: 'app.settings.blocked-empty.title'.tr(), message: 'app.settings.blocked-empty.message'.tr())
                : FutureBuilder<List<UserModel<UserAppData>>>(
                    future: UserRepository().fetchUsersByIds(ids),
                    builder: (_, snap) {
                      final users = snap.data;
                      if (users == null) return const SizedBox.shrink();
                      return ListView.separated(
                        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding), vertical: formatHeight(12)),
                        itemCount: users.length,
                        separatorBuilder: (_, _) => const Divider(color: WsColor.border, height: 1),
                        itemBuilder: (_, i) => _BlockedRow(user: users[i]),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class _BlockedRow extends StatelessWidget {
  final UserModel<UserAppData> user;
  const _BlockedRow({required this.user});

  @override
  Widget build(BuildContext context) {
    final image = user.userProfileImage?.compressedUrl ?? user.userProfileImage?.url;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: formatHeight(12)),
      child: Row(children: [
        CircleAvatar(
          radius: formatWidth(20),
          backgroundColor: WsColor.surfaceMuted,
          backgroundImage: image != null ? NetworkImage(image) : null,
          child: image == null ? Icon(WsGlyphs.user, color: WsColor.textSecondary, size: formatWidth(18)) : null,
        ),
        sw(12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("${user.firstname ?? ''} ${user.lastname ?? ''}".trim(), style: WsText.semiBold(14), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (user.pseudo != null) Text('@${user.pseudo}', style: WsText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        sw(12),
        Button(
          text: 'app.settings.unblock'.tr(),
          themeName: UiThemeKeys.buttonSecondary,
          width: formatWidth(96),
          height: formatHeight(34),
          onTap: () => UserRepository().unblockUser(uid: FirebaseAuth.instance.currentUser!.uid, blockedUid: user.id!),
        ),
      ]),
    );
  }
}
