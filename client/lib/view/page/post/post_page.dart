import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/view/widget/salon_widgets.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/post_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/util/require_login.dart';

/// Une publication seule (cible d'une notification : j'aime, commentaire, réponse), avec les mêmes actions que
/// le fil. Route racine `post/:id`, lecture invitée.
class PostPage extends HookConsumerWidget {
  final String id;

  /// Ouvre la feuille de commentaires dès que la publication est chargée (notification `comment` / `reply`).
  final bool openComments;
  const PostPage({super.key, @PathParam('id') required this.id, this.openComments = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = ref.watch(postProvider(id));
    final loaded = post.valueOrNull;
    // Une seule fois : la clé ne change qu'au passage « chargée », pas à chaque mise à jour des compteurs.
    useEffect(() {
      if (openComments && loaded != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) PostActions.openComments(context, ref, loaded);
        });
      }
      return null;
    }, [loaded != null]);

    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'app.feed.post-title'.tr(), titleStyle: WsText.feedTitle, onBack: () => context.router.pop()),
          sh(12),
          Expanded(
            child: post.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => WsEmptyState(
                icon: Iconsax.warning_2,
                title: 'app.feed.post-error-title'.tr(),
                message: 'app.feed.error-message'.tr(),
                actionLabel: 'app.feed.retry'.tr(),
                onAction: () => ref.invalidate(postProvider(id)),
              ),
              data: (p) => p == null
                  ? WsEmptyState(icon: WsGlyphs.document, title: 'app.feed.post-unavailable-title'.tr(), message: 'app.feed.post-unavailable-message'.tr())
                  : SingleChildScrollView(child: _card(context, ref, p)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, PostModel post) {
    final controller = ref.read(feedControllerProvider.notifier);
    return WsPostCard(
      post: post,
      liked: ref.watch(feedControllerProvider.select((s) => s.likedIds.contains(post.id))),
      readMoreLabel: 'app.feed.read-more'.tr(),
      goLabel: 'app.feed.go'.tr(),
      onLike: () async {
        if (!await requireLogin(context)) return;
        if (!await controller.toggleLike(post)) EasyLoading.showError('app.feed.action-failed'.tr());
      },
      onComment: () => PostActions.openComments(context, ref, post),
      onShare: () async {
        if (await requireLogin(context)) await PostActions.share(ref, post);
      },
      onGo: () => PostActions.goTo(ref, post),
      onMore: () async {
        if (await PostActions.moreOnPost(context, ref, post) && context.mounted) context.router.pop();
      },
      onMediaTap: () => context.router.root.push(MediaViewerRoute(post: post)),
      onAuthorTap: () => context.router.root.push(UserProfileRoute(uid: post.authorId, author: post.author)),
      onBoughtAtTap: post.boughtAt == null || post.boughtAt!.id.isEmpty ? null : () => context.router.root.push(EstablishmentRoute(id: post.boughtAt!.id)),
                                  onEstablishmentTap: post.salonId != null ? () => openSalon(context, ref, post.salonId!) : post.establishmentId.isEmpty ? null : () => context.router.root.push(EstablishmentRoute(id: post.establishmentId)),
    );
  }
}
