import 'dart:math' as math;

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/chat_actions.dart';
import 'package:wineshare/util/profile_actions.dart';
import 'package:wineshare/view/shell/app_shell_page.dart';
import 'package:wineshare/view/widget/people_list_sheet.dart';

/// Profil public (Figma 477:21082, p.4-9). Route racine `user/:uid`, lecture invitée.
class UserProfilePage extends HookConsumerWidget {
  final String uid;
  final PostAuthor? author;
  /// Profil de soi affiché dans l'onglet Profil du shell : ni flèche retour ni barre statique (la coque a la sienne).
  final bool asTab;
  const UserProfilePage({super.key, @PathParam('uid') required this.uid, this.author, this.asTab = false});

  ({String uid, PostAuthor? author}) get _key => (uid: uid, author: author);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileControllerProvider(_key));
    final controller = ref.read(profileControllerProvider(_key).notifier);
    final tab = useState(0);
    final expandedHeight = useState<double>(formatHeight(330)); // estimation avant mesure
    final measureKey = useMemoized(GlobalKey.new);
    final scroll = useScrollController();
    // Pli de la bio partagé entre la copie visible et la copie de mesure (I1) : sans ça, soit la mesure
    // reste toujours repliée (le "Lire plus…" tapé sur la copie visible ne bouge pas la copie offstage,
    // `_expanded` est un état interne par Element), soit elle est toujours dépliée (bandeau vide tant que
    // la bio n'est pas dépliée, la hauteur mesurée dépasse la hauteur visible repliée).
    final bioExpanded = useState(false);
    final blocked = ProfileActions.isBlocked(ref, uid);
    // Profil d'un gérant (ex. sa réponse à un avis dans les commentaires) → sa fiche (spec profil v2 §4.2).
    // Seulement si le profil est encore la page du dessus : `replace` retire la DERNIÈRE page de la pile, qui peut
    // être une autre (profil déjà quitté mais encore monté pendant l'animation de sortie, page poussée par-dessus).
    // Jamais dans l'onglet : `replace` retirerait la coque.
    ref.listen(ownedEstablishmentProvider(uid), (_, next) {
      final id = next.valueOrNull;
      if (!asTab && id != null && (ModalRoute.of(context)?.isCurrent ?? false)) context.router.replace(EstablishmentRoute(id: id));
    });
    final profile = state.profile;
    final labels = WsProfileLabels(posts: 'app.user-profile.posts'.tr(), wines: 'app.user-profile.wines'.tr(), friends: 'app.user-profile.friends'.tr(), followers: 'app.user-profile.followers'.tr(), readMore: 'app.user-profile.read-more'.tr());

    // Mesure du bloc étendu (bio variable) après chaque frame où il change.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final h = measureKey.currentContext?.size?.height;
        if (h != null && (h - expandedHeight.value).abs() > 0.5) expandedHeight.value = h;
      });
      return null;
    });

    if (state.profileLoaded && profile == null) {
      return Scaffold(
        backgroundColor: WsColor.feedBackground,
        bottomNavigationBar: asTab ? null : _tabBar(context),
        body: SafeArea(child: Column(children: [
          sh(12),
          Padding(padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)), child: WsProfileTopRow(title: 'app.user-profile.title'.tr(), onBack: () => context.router.pop(), showBack: !asTab)),
          Expanded(child: WsEmptyState(icon: Iconsax.user_remove, title: 'app.user-profile.unavailable-title'.tr(), message: 'app.user-profile.unavailable-message'.tr())),
        ])),
      );
    }
    final p = profile ?? PublicProfile(id: uid);
    final ctas = _ctas(context, ref, controller, state, p, blocked);
    // bioMaxLines identique sur les deux copies (I1) : repliée, la mesure reflète la hauteur repliée réelle
    // (pas de bandeau vide) ; au tap "Lire plus…" (onBioExpand), les deux basculent ensemble sur `null`
    // (bio entière) et la mesure suit alors la hauteur dépliée (plus de clipping).
    final bioMaxLines = bioExpanded.value ? null : WsProfileExpanded.defaultBioMaxLines;
    // Mes listes seulement : Firestore ne lit que MES amis et MES abonnés (règles), pas ceux d'un autre profil.
    final onFriends = controller.isMe ? () => showPeopleSheet(context, PeopleKind.friends) : null;
    final onFollowers = controller.isMe ? () => showPeopleSheet(context, PeopleKind.followers) : null;
    final expanded = WsProfileExpanded(profile: p, labels: labels, ctas: ctas, bioMaxLines: bioMaxLines, onBioExpand: () => bioExpanded.value = true, onFriendsTap: onFriends, onFollowersTap: onFollowers);
    final measuredExpanded = WsProfileExpanded(profile: p, labels: labels, ctas: ctas, bioMaxLines: bioMaxLines);
    final menu = controller.isMe
        ? IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: const Icon(WsGlyphs.message, color: WsColor.navy),
            tooltip: 'app.user-profile.messages'.tr(), onPressed: () => context.router.root.push(const MessagesRoute()))
        : IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: const Icon(WsGlyphs.more, color: WsColor.navy),
            onPressed: () => ProfileActions.more(context, ref, uid: uid, name: p.firstname.isEmpty ? p.displayName : p.firstname, blocked: blocked));
    final tabs = ['app.user-profile.tabs.posts'.tr(), 'app.user-profile.tabs.tastings'.tr(), 'app.user-profile.tabs.badges'.tr()];
    final header = WsProfileHeaderDelegate(
      title: 'app.user-profile.title'.tr(), topPadding: MediaQuery.paddingOf(context).top + formatHeight(12),
      expanded: expanded, expandedHeight: expandedHeight.value,
      condensed: WsProfileCondensed(profile: p, subtitle: 'app.user-profile.condensed'.tr(namedArgs: {'posts': '${p.postCount}', 'friends': '${p.friendCount}'})),
      onBack: () => context.router.pop(), action: menu, showBack: !asTab,
    );
    final range = header.maxExtent - header.minExtent;

    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      bottomNavigationBar: asTab ? null : _tabBar(context),
      body: Stack(children: [
        // Mesure hors écran du bloc étendu (même largeur que la page)
        Offstage(child: Padding(padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)), child: KeyedSubtree(key: measureKey, child: measuredExpanded))),
        NotificationListener<ScrollEndNotification>(
          onNotification: (_) {
            _snap(scroll, range);
            return false;
          },
          child: CustomScrollView(controller: scroll, slivers: [
            SliverPersistentHeader(pinned: true, delegate: header),
            if (!blocked)
              SliverPersistentHeader(pinned: true, delegate: _TabsDelegate(WsSectionTabs(labels: tabs, index: tab.value, onChanged: (i) => tab.value = i, style: WsSectionTabsStyle.profile))),
            if (blocked)
              SliverFillRemaining(hasScrollBody: false, child: WsEmptyState(icon: WsGlyphs.forbidden, title: 'app.user-profile.blocked-title'.tr(), message: 'app.user-profile.blocked-message'.tr()))
            else
              _content(context, ref, controller, state, p, tab.value),
            // Remplissage : le défilement max doit couvrir toute la plage du header, sinon un contenu
            // court le fige à mi-course (condensé jamais affiché, retour hors écran). `precedingScrollExtent` compte le
            // header épinglé pour son maxExtent → hauteur = vue − (minExtent du header + onglets + contenu).
            SliverLayoutBuilder(builder: (context, c) => SliverToBoxAdapter(child: SizedBox(height: math.max(0, c.viewportMainAxisExtent - c.precedingScrollExtent + range)))),
          ]),
        ),
      ]),
    );
  }

  /// Aimant : un geste arrêté à mi-course termine vers l'étendu ou le condensé le plus proche —
  /// jamais d'en-tête à moitié estompé sans bouton retour. Reporté en microtâche : pas d'animation lancée
  /// pendant la fin de l'activité de défilement qui émet la notification.
  static void _snap(ScrollController scroll, double range) {
    if (!scroll.hasClients) return;
    final offset = scroll.offset;
    if (offset <= 0 || offset >= range) return;
    Future.microtask(() => scroll.animateTo(offset < range / 2 ? 0 : range, duration: const Duration(milliseconds: 200), curve: Curves.easeOut));
  }

  /// Barre d'onglets statique (p-004 à p-009) : aucun onglet actif, un tap ramène au shell sur cet onglet
  /// (`navigateNamed` réutilise la page `app` déjà empilée et retire le profil — spec profil v2 §4.3).
  Widget _tabBar(BuildContext context) => WsTabBar(
      index: -1, items: AppShellPage.items, onTap: (i) => context.router.root.navigateNamed('app/shell/${AppShellPage.tabPaths[i]}'));

  Widget _ctas(BuildContext context, WidgetRef ref, ProfileController controller, ProfileState state, PublicProfile p, bool blocked) {
    Widget primary(String text, VoidCallback onTap, {bool loading = false}) => Button(
        text: text, themeName: UiThemeKeys.buttonPrimary, height: formatHeight(WsDimens.ctaHeight), isLoading: loading, onTap: onTap,
        decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.profileRadius))), buttonTextStyle: WsText.publishButton);
    Widget secondary(String text, VoidCallback onTap) => Button(
        text: text, themeName: UiThemeKeys.buttonSecondary, height: formatHeight(WsDimens.ctaHeight), onTap: onTap,
        decoration: BoxDecoration(border: Border.all(color: WsColor.secondaryButtonBorder), borderRadius: BorderRadius.circular(r(WsDimens.profileRadius))), buttonTextStyle: WsText.publishButtonSecondary);
    // Mon compte est déclaré AUSSI en racine (`MyAccountRootRoute`) et poussé au-dessus du profil : pile [app, profil,
    // mon compte], Enregistrer / retour (`popForced`) ramènent au profil, rafraîchi par son stream. `navigateNamed(
    // 'app/profile/my-account')` créait un ProfileParent avec cette seule page et retirait le profil : son `popForced`
    // vidait le routeur imbriqué → page vide.
    if (controller.isMe) return primary('app.user-profile.edit'.tr(), () => context.router.root.push(const MyAccountRootRoute()));
    if (blocked) return secondary('app.user-profile.actions.unblock'.tr(), () => ProfileActions.unblock(ref, uid));
    // Suivre et Contacter seulement quand le profil est chargé ET existe : avant le premier snapshot le bouton
    // clignoterait (et `canFollow` le refuserait) ; sans doc `users`, la conversation aurait un en-tête vide (spec v2 §4.1).
    if (!state.profileLoaded || state.profileMissing) return const SizedBox.shrink();
    final name = p.firstname.isEmpty ? p.displayName : p.firstname;
    return Row(children: [
      Expanded(child: primary(state.isFollowing ? 'app.user-profile.following'.tr() : 'app.user-profile.follow'.tr(), () => ProfileActions.toggleFollow(context, ref, key: _key, name: name), loading: state.busyFollow)),
      sw(WsDimens.ctaGap),
      Expanded(child: secondary('app.user-profile.contact'.tr(), () => ChatActions.open(context, ref, uid))),
    ]);
  }

  Widget _content(BuildContext context, WidgetRef ref, ProfileController controller, ProfileState state, PublicProfile p, int tab) {
    final pad = EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(WsDimens.gridGap), formatWidth(WsDimens.hPadding), formatHeight(WsDimens.profileInnerGap));
    // Pagination déclenchée par index ; jamais pendant le build (Riverpod interdit de modifier un provider
    // dans `itemBuilder`) → reportée après la frame. `loadMore` se garde lui-même (loadingMore/exhausted).
    void maybeLoadMore(int i) {
      if (i < state.posts.length - 6) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadMore());
    }
    if (tab == 2) {
      return SliverPadding(
        padding: pad.copyWith(top: formatHeight(WsDimens.profileInnerGap)),
        sliver: SliverList.separated(
          itemCount: WsBadge.values.length,
          separatorBuilder: (_, _) => sh(WsDimens.badgeCardGap),
          itemBuilder: (context, i) {
            final badge = WsBadge.values[i];
            final progress = WsBadgeProgress.of(p.badgeXp[badge.id] ?? 0);
            return WsBadgeCard(badge: badge, progress: progress, labels: _badgeLabels(badge, progress), onTap: () => showWsBadgeSheet(context, badge: badge, progress: progress, labels: _sheetLabels(badge, progress)));
          },
        ),
      );
    }
    if (!state.postsLoaded) return const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()));
    // Erreur (ex. index Firestore manquant) : distincte d'un profil réellement vide, sinon la recette
    // device valide un faux « Aucune publication » au lieu de révéler le problème (I2).
    if (state.error != null && state.posts.isEmpty) {
      return SliverFillRemaining(hasScrollBody: false, child: WsEmptyState(icon: Iconsax.warning_2, title: 'app.user-profile.error-title'.tr(), message: 'app.user-profile.error-message'.tr(),
          actionLabel: 'app.feed.retry'.tr(), onAction: () => ref.invalidate(profileControllerProvider(_key))));
    }
    if (state.posts.isEmpty) {
      return SliverFillRemaining(hasScrollBody: false, child: tab == 0
          ? WsEmptyState(icon: Iconsax.gallery, title: 'app.user-profile.empty-posts-title'.tr(), message: 'app.user-profile.empty-posts-message'.tr())
          : WsEmptyState(icon: WsGlyphs.glass, title: 'app.user-profile.empty-tastings-title'.tr(), message: 'app.user-profile.empty-tastings-message'.tr()));
    }
    if (tab == 0) {
      return SliverPadding(
        padding: pad,
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: WsDimens.gridGap, crossAxisSpacing: WsDimens.gridGap, childAspectRatio: WsDimens.gridAspect),
          itemCount: state.posts.length,
          itemBuilder: (context, i) { maybeLoadMore(i); final post = state.posts[i]; return WsPostTile(post: post, onTap: () => context.router.root.push(MediaViewerRoute(post: post))); },
        ),
      );
    }
    return SliverPadding(
      padding: pad.copyWith(top: formatHeight(WsDimens.profileInnerGap)),
      sliver: SliverList.separated(
        itemCount: state.posts.length,
        separatorBuilder: (_, _) => sh(WsDimens.tastingGap),
        itemBuilder: (context, i) { maybeLoadMore(i); return WsTastingCard(post: state.posts[i], readMoreLabel: 'app.user-profile.read-more'.tr()); },
      ),
    );
  }

  static String _levelName(WsBadgeLevel l) => 'app.user-profile.badge.level.${l.name}'.tr();

  static WsBadgeLabels _badgeLabels(WsBadge b, WsBadgeProgress pr) => WsBadgeLabels(
        name: 'app.user-profile.badge.${b.id}.name'.tr(), description: 'app.user-profile.badge.${b.id}.description'.tr(),
        levelOf: pr.level == null ? '' : 'app.user-profile.badge.level-of'.tr(namedArgs: {'name': _levelName(pr.level!)}),
        notStarted: 'app.user-profile.badge.not-started'.tr(), levelMax: 'app.user-profile.badge.level-max'.tr(),
        xp: 'app.user-profile.badge.xp'.tr(namedArgs: {'xp': '${pr.progress}', 'target': '${pr.target}'}),
      );

  static WsBadgeSheetLabels _sheetLabels(WsBadge b, WsBadgeProgress pr) => WsBadgeSheetLabels(
        name: 'app.user-profile.badge.${b.id}.name'.tr(), description: 'app.user-profile.badge.${b.id}.description'.tr(),
        levelIndex: 'app.user-profile.badge.level-index'.tr(namedArgs: {'i': '${pr.level?.number ?? 0}'}),
        progressTo: pr.next == null ? '' : 'app.user-profile.badge.progress-to'.tr(namedArgs: {'level': _levelName(pr.next!)}),
        xp: 'app.user-profile.badge.xp'.tr(namedArgs: {'xp': '${pr.progress}', 'target': '${pr.target}'}),
        remaining: 'app.user-profile.badge.remaining'.tr(namedArgs: {'n': '${pr.remaining}'}),
        allLevels: 'app.user-profile.badge.all-levels'.tr(),
        levels: [for (final l in WsBadgeLevel.values) WsLevelLabels(name: _levelName(l), condition: 'app.user-profile.badge.condition.${b.id}.${l.name}'.tr(), mention: 'app.user-profile.badge.visible'.tr())],
      );
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  final Widget tabs;
  _TabsDelegate(this.tabs);
  double get _h => formatHeight(WsDimens.tabPadding * 2 + 18 + WsDimens.tabActiveLine); // texte 12 ≈ 18 de hauteur de ligne
  @override
  double get maxExtent => _h;
  @override
  double get minExtent => _h;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Material(
        color: WsColor.feedBackground,
        // Hauteur forcée : l'enfant d'un header épinglé doit remplir exactement l'extent déclaré
        // (sinon `layoutExtent exceeds paintExtent`). Trait d'onglet aligné en bas.
        child: SizedBox(
          height: _h,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
            child: Align(alignment: Alignment.bottomCenter, child: tabs),
          ),
        ),
      );
  @override
  bool shouldRebuild(_TabsDelegate old) => old.tabs != tabs;
}
