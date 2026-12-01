import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:core_kosmos/core_kosmos.dart' show ConsumerState, ConsumerStatefulWidget, userProvider;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart' show ProviderScope;
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/auth_session.dart';
import 'package:wineshare/util/reconnect.dart';
import 'package:wineshare/view/shell/reward_host.dart';

class AppShellPage extends ConsumerStatefulWidget {
  const AppShellPage({super.key});

  /// Publics : réutilisés par la barre statique du profil (spec profil v2 §4.3), même ordre que `routes`.
  static const tabPaths = ['home', 'events', 'map', 'explore', 'my-profile'];
  static final List<WsTabItem> items = [
    WsTabItem(label: 'app.tabs.home'.tr(), icon: WsGlyphs.home, activeIcon: WsGlyphs.homeFilled),
    WsTabItem(label: 'app.tabs.events'.tr(), icon: WsGlyphs.calendar, activeIcon: WsGlyphs.calendarFilled),
    WsTabItem(label: 'app.tabs.map'.tr(), icon: WsGlyphs.location, activeIcon: WsGlyphs.locationFilled),
    // Loupe à manche de la maquette (p-013, p-040). Le couple search_normal / search_normal5 décalait l'icône active d'~12 dp (glyphe plein mal centré dans la police Iconsax 0.0.8).
    WsTabItem(label: 'app.tabs.explore'.tr(), icon: WsGlyphs.search, activeIcon: WsGlyphs.searchFilled),
    WsTabItem(label: 'app.tabs.profile'.tr(), icon: WsGlyphs.profile, activeIcon: WsGlyphs.profileFilled),
  ];

  @override
  ConsumerState<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends ConsumerState<AppShellPage> {
  StreamSubscription<User?>? _auth;

  @override
  void initState() {
    super.initState();
    _auth = clearUserWhenSignedOut(FirebaseAuth.instance.authStateChanges(), () => ref.read(userProvider).clear());
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RewardHost(
        child: AutoTabsRouter(
          routes: const [HomeRoute(), EventsRoute(), MapRoute(), ExploreRoute(), ProfileTabRoute()],
          builder: (context, child, animation) {
            final tabs = AutoTabsRouter.of(context);
            return Scaffold(
              backgroundColor: WsColor.background,
              body: WsOfflineBanner(
                offlineLabel: 'app.offline'.tr(),
                onBackOnline: () => refreshOnReconnect(ProviderScope.containerOf(context)),
                child: child,
              ),
              bottomNavigationBar: WsTabBar(index: tabs.activeIndex, onTap: tabs.setActiveIndex, items: AppShellPage.items),
            );
          },
        ),
      );
}
