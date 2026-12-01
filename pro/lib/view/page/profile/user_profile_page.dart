import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';

/// Profil d'un particulier en lecture seule (R14), ouvert depuis le chat : ni suivi, ni contact, ni onglets.
class UserProfilePage extends ConsumerWidget {
  final String uid;
  const UserProfilePage({super.key, @PathParam('uid') required this.uid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(peerProfileControllerProvider(uid));
    final labels = WsProfileLabels(
      posts: 'app.user-profile.posts'.tr(),
      wines: 'app.user-profile.wines'.tr(),
      friends: 'app.user-profile.friends'.tr(),
      followers: 'app.user-profile.followers'.tr(),
      readMore: 'app.user-profile.read-more'.tr(),
    );
    final pad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          Padding(padding: pad, child: WsProfileTopRow(title: 'app.user-profile.title'.tr(), onBack: () => context.router.pop())),
          Expanded(
            child: state.profileLoaded && state.profile == null
                ? WsEmptyState(icon: Iconsax.user_remove, title: 'app.user-profile.unavailable-title'.tr(), message: 'app.user-profile.unavailable-message'.tr())
                : CustomScrollView(slivers: [
                    SliverPadding(
                      padding: pad,
                      sliver: SliverToBoxAdapter(child: WsProfileExpanded(profile: state.profile ?? PublicProfile(id: uid), labels: labels, ctas: const SizedBox.shrink())),
                    ),
                    if (!state.postsLoaded)
                      const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
                    else if (state.posts.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: WsEmptyState(icon: Iconsax.gallery, title: 'app.user-profile.empty-posts-title'.tr(), message: 'app.user-profile.empty-posts-message'.tr()),
                      )
                    else
                      SliverPadding(
                        padding: pad.copyWith(top: formatHeight(WsDimens.gridGap), bottom: formatHeight(WsDimens.profileInnerGap)),
                        sliver: SliverGrid.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: WsDimens.gridGap, crossAxisSpacing: WsDimens.gridGap, childAspectRatio: WsDimens.gridAspect),
                          itemCount: state.posts.length,
                          itemBuilder: (context, i) => WsPostTile(post: state.posts[i]),
                        ),
                      ),
                  ]),
          ),
        ]),
      ),
    );
  }
}
