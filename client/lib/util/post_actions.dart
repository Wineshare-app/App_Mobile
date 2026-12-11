import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:map_launcher/map_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wineshare/consts/app_consts.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/view/page/post/edit_post_sheet.dart';
import 'package:wineshare/view/page/report/report_page.dart';

enum _PostMore { reportPost, reportUser, block }
enum _MyPostMore { edit, delete }
enum _CommentMore { reportUser, block }

/// Uid de la session Firebase (et non de `userProvider`, qui peut être périmé : tickets 49, 50). Remplaçable en test.
String? Function() currentAuthUid = () => FirebaseAuth.instance.currentUser?.uid;

abstract class PostActions {
  static DocumentReference _users(String uid) => FirebaseFirestore.instance.collection(FsCollections.users).doc(uid);
  static DocumentReference _post(String id) => FirebaseFirestore.instance.collection(FsCollections.posts).doc(id);

  /// Partage natif ; le compteur n'est incrémenté que si l'utilisateur a bien partagé.
  static Future<void> share(WidgetRef ref, PostModel post) async {
    final text = post.wineName == null
        ? 'app.feed.share-text-no-wine'.tr(namedArgs: {
            'name': post.author.displayName,
            'place': post.establishment.name,
            'url': '$kShareBaseUrl/posts/${post.id}',
          })
        : 'app.feed.share-text'.tr(namedArgs: {
            'name': post.author.displayName,
            'wine': post.wineName!,
            'place': post.establishment.name,
            'url': '$kShareBaseUrl/posts/${post.id}',
          });
    try {
      final result = await SharePlus.instance.share(ShareParams(text: text));
      if (result.status == ShareResultStatus.success) await recordShare(ref.read(postRepositoryProvider), post.id, ref.read(myUidProvider));
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }

  /// Après un partage abouti : le compteur, puis le document `posts/{id}/shares/{uid}` dont la création notifie l'auteur du post
  /// (une fois par compte et par publication, côté serveur). Ce second geste est une MEILLEURE TENTATIVE : refusé (règles pas encore
  /// déployées) ou hors ligne, il est journalisé et n'annule ni le partage ni le compteur.
  static Future<void> recordShare(PostRepository posts, String postId, String? uid) async {
    await posts.incrementShare(postId);
    if (uid == null) return;
    try {
      await posts.markShared(postId: postId, uid: uid);
    } catch (e) {
      debugPrint('partage de $postId : notification de l\'auteur impossible ($e)');
    }
  }

  /// « S'y rendre » : première app de cartes installée (Google Maps / Apple Plans / Waze…).
  /// Compte comme un itinéraire pour l'établissement du post quand une app de cartes s'est ouverte.
  static Future<void> goTo(WidgetRef ref, PostModel post) async {
    final e = post.establishment;
    if (e.lat == null || e.lng == null) return;
    final stats = ref.read(statsRecorderProvider);
    final maps = await MapLauncher.installedMaps;
    if (maps.isEmpty) return;
    await maps.first.showDirections(destination: Coords(e.lat!, e.lng!), destinationTitle: e.name);
    if (post.establishmentId.isNotEmpty) stats.record(StatMetric.directions, post.establishmentId);
  }

  /// « ⋯ » d'un post (p.14). Sur son propre post : Modifier / Supprimer. Renvoie `true` si le post a été supprimé.
  static Future<bool> moreOnPost(BuildContext context, WidgetRef ref, PostModel post) async {
    // Session Firebase d'abord : un propriétaire est forcément connecté, requireLogin ne sert qu'à l'invité.
    if ((currentAuthUid() == null && !await requireLogin(context)) || !context.mounted) return false;
    if (post.authorId == currentAuthUid()) return _moreOnMyPost(context, ref, post);
    final choice = await showWsActionSheet<_PostMore>(context, title: 'app.feed.actions.title'.tr(), actions: [
      WsSheetAction(label: 'app.feed.actions.report-post'.tr(), value: _PostMore.reportPost),
      WsSheetAction(label: 'app.feed.actions.report-user'.tr(), value: _PostMore.reportUser),
      WsSheetAction(label: 'app.feed.actions.block'.tr(), value: _PostMore.block, destructive: true),
    ]);
    if (choice == null || !context.mounted) return false;
    switch (choice) {
      case _PostMore.reportPost:
        context.router.root.push(ReportRoute(objectRef: _post(post.id), kind: ReportKind.post));
      case _PostMore.reportUser:
        context.router.root.push(ReportRoute(objectRef: _users(post.authorId), kind: ReportKind.user));
      case _PostMore.block:
        await block(context, uid: post.authorId, name: post.author.displayName);
    }
    return false;
  }

  static Future<bool> _moreOnMyPost(BuildContext context, WidgetRef ref, PostModel post) async {
    final choice = await showWsActionSheet<_MyPostMore>(context, title: 'app.feed.actions.title'.tr(), actions: [
      WsSheetAction(label: 'app.feed.comments.edit'.tr(), value: _MyPostMore.edit),
      WsSheetAction(label: 'app.feed.comments.delete'.tr(), value: _MyPostMore.delete, destructive: true),
    ]);
    if (choice == null || !context.mounted) return false;
    switch (choice) {
      case _MyPostMore.edit:
        await showEditPostSheet(context, ref, post);
        return false;
      case _MyPostMore.delete:
        return deletePost(context, ref, post);
    }
  }

  /// Confirmation, puis Firestore d'abord (le post ne s'affiche jamais avec une image cassée), les médias Storage au mieux.
  /// Renvoie `true` si le post est supprimé.
  static Future<bool> deletePost(BuildContext context, WidgetRef ref, PostModel post) async {
    final ok = await showWsConfirmDialog(
      context,
      icon: WsGlyphs.trash,
      title: 'app.feed.actions.delete-post-title'.tr(),
      message: 'app.feed.actions.delete-post-message'.tr(),
      confirmLabel: 'app.feed.actions.delete-post-confirm'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: true,
    );
    if (!ok) return false;
    try {
      await ref.read(postRepositoryProvider).delete(post);
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
      return false;
    }
    ref.read(feedControllerProvider.notifier).forget(post.id);
    final storage = ref.read(mediaStorageProvider);
    final isVideo = post.media.any((m) => m.type == PostMediaType.video);
    final base = 'posts/${post.authorId}/${post.id}';
    // Au mieux : sans attendre, pour ne pas retarder la fermeture de la page.
    unawaited(storage.delete('$base.${isVideo ? 'mp4' : 'jpg'}'));
    if (isVideo) unawaited(storage.delete('${base}_thumb.jpg'));
    return true;
  }

  /// « ⋯ » d'un commentaire (p.17). Renvoie `true` si l'auteur a été bloqué (la feuille refiltre).
  /// Sur son propre commentaire : rien (jamais « Signaler / Bloquer » sur soi) ; la feuille y propose Modifier / Supprimer.
  static Future<bool> moreOnComment(BuildContext context, WidgetRef ref, PostModel post, CommentModel comment) async {
    if (comment.sender.id == ref.read(myUidProvider)) return false;
    if (!await requireLogin(context) || !context.mounted) return false;
    final choice = await showWsActionSheet<_CommentMore>(context, title: 'app.feed.actions.title'.tr(), actions: [
      WsSheetAction(label: 'app.feed.actions.report-user'.tr(), value: _CommentMore.reportUser),
      WsSheetAction(label: 'app.feed.actions.block'.tr(), value: _CommentMore.block, destructive: true),
    ]);
    if (choice == null || !context.mounted) return false;
    switch (choice) {
      case _CommentMore.reportUser:
        context.router.root.push(ReportRoute(objectRef: _users(comment.sender.id), kind: ReportKind.user));
        return false;
      case _CommentMore.block:
        return block(context, uid: comment.sender.id, name: comment.sender.displayName);
    }
  }

  /// Confirmation puis `metadata.bloquedUsers` ; le FeedController est recréé par le provider (posts masqués).
  /// Renvoie `true` si le blocage a bien eu lieu.
  static Future<bool> block(BuildContext context, {required String uid, required String name}) async {
    final ok = await showWsConfirmDialog(
      context,
      icon: WsGlyphs.forbidden,
      title: 'app.feed.actions.block-title'.tr(namedArgs: {'name': name}),
      message: 'app.feed.actions.block-message'.tr(),
      confirmLabel: 'app.feed.actions.block-confirm'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: true,
    );
    if (!ok) return false;
    try {
      await applyBlock(me: FirebaseAuth.instance.currentUser!.uid, uid: uid);
      return true;
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
      return false;
    }
  }

  /// Bloquer (spec profil v2 §4.4) : blocage obligatoire, puis désabonnement et fin de l'amitié (contrat tm-reseau),
  /// chacun en try/catch — un lien non retiré est logué, il n'annule jamais le blocage.
  static Future<void> applyBlock({required String me, required String uid, UserRepository? users, FollowRepository? follows, FriendRepository? friends}) async {
    await (users ?? UserRepository()).blockUser(uid: me, blockedUid: uid);
    for (final unlink in [() => (follows ?? FollowRepository()).unfollow(me, uid), () => (friends ?? FriendRepository()).unlink(me, uid)]) {
      try {
        await unlink();
      } catch (e) {
        debugPrint('blocage de $uid : lien non retiré ($e)');
      }
    }
  }

  /// Feuille des commentaires (p.15) ; invité : lecture libre, envoi → mur.
  /// `blockedNotifier` permet à la feuille de se refiltrer en direct si un auteur est bloqué pendant qu'elle est ouverte.
  static Future<void> openComments(BuildContext context, WidgetRef ref, PostModel post) async {
    final user = ref.read(userProvider).user;
    final uid = ref.read(myUidProvider);
    final blockedNotifier = ValueNotifier<Set<String>>(ref.read(feedControllerProvider).blockedIds);
    try {
      await showWsCommentsSheet(
        context,
        comments: ref.read(commentRepositoryProvider).watch(post.id),
        labels: WsCommentsLabels(
          title: 'app.feed.comments.title'.tr(), hint: 'app.feed.comments.hint'.tr(),
          emptyTitle: 'app.feed.comments.empty-title'.tr(), emptyMessage: 'app.feed.comments.empty-message'.tr(),
          actionsTitle: 'app.feed.actions.title'.tr(), edit: 'app.feed.comments.edit'.tr(), delete: 'app.feed.comments.delete'.tr(),
          editing: 'app.feed.comments.editing'.tr(), deleteTitle: 'app.feed.comments.delete-title'.tr(),
          deleteMessage: 'app.feed.comments.delete-message'.tr(), deleteConfirm: 'app.feed.comments.delete-confirm'.tr(), cancel: 'utils.cancel'.tr(),
        ),
        blockedIdsListenable: blockedNotifier,
        canInteract: uid != null && currentAuthUid() == uid,
        currentUserId: uid,
        onRequireLogin: () async {
          // Firebase connecté mais session de l'app pas encore chargée : requireLogin renverrait true sans rien afficher.
          if (currentAuthUid() != null) return EasyLoading.showError('app.feed.action-failed'.tr());
          await requireLogin(context);
        },
        onMore: (comment) async {
          if (await moreOnComment(context, ref, post, comment)) blockedNotifier.value = {...blockedNotifier.value, comment.sender.id};
        },
        onEdit: (comment, text, note) async {
          try {
            await ref.read(commentRepositoryProvider).update(postId: post.id, commentId: comment.id, text: text, note: note);
          } catch (_) {
            EasyLoading.showError('app.feed.action-failed'.tr());
          }
        },
        onDelete: (comment) async {
          try {
            await ref.read(commentRepositoryProvider).delete(postId: post.id, commentId: comment.id);
          } catch (_) {
            EasyLoading.showError('app.feed.action-failed'.tr());
          }
        },
        onSenderTap: (sender) {
          Navigator.of(context).pop();
          context.router.root.push(UserProfileRoute(uid: sender.id, author: sender));
        },
        onSend: (text, note, replyTo) async {
          if (uid == null || user == null) return;
          try {
            await ref.read(commentRepositoryProvider).add(
                  postId: post.id,
                  draft: CommentModel(
                    sender: PostAuthor(id: uid, firstname: user.firstname ?? '', lastname: user.lastname ?? '', pseudo: user.pseudo ?? '', userProfileImage: user.userProfileImage),
                    commentary: text,
                    note: note,
                    metadata: replyTo == null ? null : {'replyTo': replyTo.toJson()},
                  ),
                );
          } catch (_) {
            EasyLoading.showError('app.feed.action-failed'.tr());
          }
        },
      );
    } finally {
      blockedNotifier.dispose();
    }
  }
}
