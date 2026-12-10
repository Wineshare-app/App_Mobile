import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/view/widget/salon_widgets.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/publish_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/view/widget/notification_bell.dart';

/// Fil « Accueil » (p.13/p.16, Figma 477:5067 / 477:5284).
class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  Future<void> _openCapture(BuildContext context, WidgetRef ref) async {
    if (await requireLogin(context) && context.mounted) {
      ref.invalidate(publishControllerProvider);
      context.router.root.push(const CaptureRoute());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(feedControllerProvider);
    final controller = ref.read(feedControllerProvider.notifier);
    final user = ref.watch(userProvider.select((u) => u.user));
    final scroll = useScrollController();
    useEffect(() {
      void onScroll() {
        if (scroll.position.pixels > scroll.position.maxScrollExtent - formatHeight(600)) controller.loadMore();
      }
      scroll.addListener(onScroll);
      return () => scroll.removeListener(onScroll);
    }, [scroll, controller]);

    final posts = feed.visible;
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      floatingActionButton: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openCapture(context, ref),
        child: SizedBox(
          key: const Key('home-fab-touch'), width: formatWidth(WsDimens.fabTouch), height: formatWidth(WsDimens.fabTouch),
          child: Center(
            child: SizedBox(
              key: const Key('home-fab-disc'), width: formatWidth(WsDimens.fabSize), height: formatWidth(WsDimens.fabSize),
              child: FloatingActionButton(
                backgroundColor: WsColor.primaryFeed, foregroundColor: WsColor.white, shape: const CircleBorder(),
                onPressed: () => _openCapture(context, ref),
                child: const Icon(WsGlyphs.add, size: WsDimens.fabGlyph),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(
            title: 'app.tabs.home'.tr(),
            titleStyle: WsText.feedTitle,
            leading: GestureDetector(
              onTap: () async {
                if (await requireLogin(context) && context.mounted) context.router.root.pushNamed('app/profile');
              },
              child: WsAvatar(url: user?.userProfileImage?.compressedUrl ?? user?.userProfileImage?.url, size: WsDimens.headerAvatar),
            ),
            action: const NotificationBell(),
          ),
          sh(12),
          Expanded(
            child: feed.error != null && posts.isEmpty
                ? WsEmptyState(icon: Iconsax.warning_2, title: 'app.feed.error-title'.tr(), message: 'app.feed.error-message'.tr(), actionLabel: 'app.feed.retry'.tr(), onAction: () => ref.invalidate(feedControllerProvider))
                : !feed.loaded
                    ? const Center(child: CircularProgressIndicator())
                    : posts.isEmpty
                        ? WsEmptyState(icon: WsGlyphs.home, title: 'app.feed.empty-title'.tr(), message: 'app.feed.empty-message'.tr())
                        : RefreshIndicator(
                            onRefresh: controller.refresh,
                            child: ListView.builder(
                              controller: scroll,
                              padding: EdgeInsets.only(bottom: formatHeight(80)),
                              itemCount: posts.length + (feed.loadingMore ? 1 : 0),
                              itemBuilder: (context, i) {
                                if (i == posts.length) return Padding(padding: EdgeInsets.all(formatHeight(16)), child: const Center(child: CircularProgressIndicator()));
                                final post = posts[i];
                                return WsPostCard(
                                  post: post,
                                  liked: feed.likedIds.contains(post.id),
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
                                  onMore: () => PostActions.moreOnPost(context, ref, post),
                                  onMediaTap: () => context.router.root.push(MediaViewerRoute(post: post)),
                                  onAuthorTap: () => context.router.root.push(UserProfileRoute(uid: post.authorId, author: post.author)),
                                  onBoughtAtTap: post.boughtAt == null || post.boughtAt!.id.isEmpty ? null : () => context.router.root.push(EstablishmentRoute(id: post.boughtAt!.id)),
                                  onEstablishmentTap: post.salonId != null ? () => openSalon(context, ref, post.salonId!) : post.establishmentId.isEmpty ? null : () => context.router.root.push(EstablishmentRoute(id: post.establishmentId)),
                                );
                              },
                            ),
                          ),
          ),
        ]),
      ),
    );
  }
}
