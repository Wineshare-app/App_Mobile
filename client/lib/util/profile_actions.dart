import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/meta_events.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/view/page/report/report_page.dart';

enum _ProfileMenu { report, block, unblock }

/// Actions de la page profil (spec §6) : menu ⋯, Suivre/Suivi, Débloquer. Contacter = `ChatActions.open` (spec profil v2 §4.1).
class ProfileActions {
  static bool isBlocked(WidgetRef ref, String uid) => ref.watch(userProvider).metadata?.bloquedUsers.contains(uid) ?? false;

  static Future<void> more(BuildContext context, WidgetRef ref, {required String uid, required String name, required bool blocked}) async {
    if (!await requireLogin(context) || !context.mounted) return;
    final choice = await showWsActionSheet<_ProfileMenu>(context, title: 'app.user-profile.actions.title'.tr(), actions: [
      WsSheetAction(label: 'app.user-profile.actions.report'.tr(), value: _ProfileMenu.report),
      blocked
          ? WsSheetAction(label: 'app.user-profile.actions.unblock'.tr(), value: _ProfileMenu.unblock)
          : WsSheetAction(label: 'app.user-profile.actions.block'.tr(), value: _ProfileMenu.block, destructive: true),
    ]);
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _ProfileMenu.report:
        context.router.root.push(ReportRoute(objectRef: FirebaseFirestore.instance.collection(FsCollections.users).doc(uid), kind: ReportKind.user));
      case _ProfileMenu.block:
        await PostActions.block(context, uid: uid, name: name);
      case _ProfileMenu.unblock:
        await unblock(ref, uid);
    }
  }

  static Future<void> unblock(WidgetRef ref, String uid) async {
    final me = ref.read(userProvider).user?.id;
    if (me == null) return;
    await ref.read(userRepositoryProvider).unblockUser(uid: me, blockedUid: uid);
  }

  /// Suivre / Suivi (confirmation avant de ne plus suivre). Invité → mur.
  static Future<void> toggleFollow(BuildContext context, WidgetRef ref, {required ({String uid, PostAuthor? author}) key, required String name}) async {
    if (!await requireLogin(context) || !context.mounted) return;
    final controller = ref.read(profileControllerProvider(key).notifier);
    if (ref.read(profileControllerProvider(key)).isFollowing) {
      final ok = await showWsConfirmDialog(context, icon: Iconsax.user_minus, title: 'app.user-profile.unfollow-title'.tr(namedArgs: {'name': name}),
          message: 'app.user-profile.unfollow-message'.tr(), confirmLabel: 'app.user-profile.unfollow-confirm'.tr(), cancelLabel: 'utils.cancel'.tr(), destructive: true);
      if (!ok) return;
    }
    final wasFollowing = ref.read(profileControllerProvider(key)).isFollowing;
    if (!await controller.toggleFollow()) {
      EasyLoading.showError('app.offline'.tr());
    } else if (!wasFollowing && context.mounted && ref.read(profileControllerProvider(key)).isFollowing) {
      unawaited(MetaEvents.follow());
    }
  }
}
