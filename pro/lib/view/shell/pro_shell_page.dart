import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/provider/auth_session_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/util/reconnect.dart';
import 'package:wineshare_pro/view/widget/establishment_form.dart';

/// Shell pro (barre du bas de p-093) : 5 items pour 4 onglets.
///
/// « Paramètres » n'est PAS un onglet plein écran — p-098 a une flèche retour
/// et aucune barre d'onglets. L'item pousse `ProfileParentRoute` (enfant
/// initial : `SafeSettingsRoute`) sur le routeur `app`, donc au-dessus du shell.
/// `context.router` dans ce builder est bien le StackRouter de `app` :
/// `AutoTabsRouter` n'installe qu'un `RouterScope` + un `TabsRouterScope`,
/// jamais un `StackRouterScope`, et `context.router` lit ce dernier.
class ProShellPage extends ConsumerWidget {
  const ProShellPage({super.key});

  static const int _settingsIndex = 4;

  /// « Carte » = la carte des VINS → verre à pied, pas une épingle de carte.
  static final List<WsTabItem> _items = [
    WsTabItem(label: 'app.tabs.establishment'.tr(), icon: WsGlyphs.home, activeIcon: WsGlyphs.homeFilled),
    WsTabItem(label: 'app.tabs.events'.tr(), icon: WsGlyphs.calendar, activeIcon: WsGlyphs.calendarFilled),
    WsTabItem(label: 'app.tabs.wine-list'.tr(), icon: WsGlyphs.glass, activeIcon: WsGlyphs.glass),
    WsTabItem(label: 'app.tabs.messages'.tr(), icon: WsGlyphs.message, activeIcon: WsGlyphs.messageFilled),
    WsTabItem(label: 'app.tabs.settings'.tr(), icon: WsGlyphs.setting, activeIcon: WsGlyphs.setting),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(authSessionSyncProvider);
    return AutoTabsRouter(
        routes: const [EstablishmentTabRouter(), EventsTabRoute(), WineListTabRoute(), MessagesTabRoute()],
        builder: (context, child, animation) {
          final tabs = AutoTabsRouter.of(context);

          /// Quitter l'onglet « Établissement » avec des modifications non enregistrées ouvre
          /// p-095. Le shell est le SEUL endroit qui voit ce changement d'onglet : la page de
          /// l'onglet est démontée sans qu'aucun `pop` ne la traverse.
          Future<void> go(int i) async {
            // Retoucher l'onglet actif le ramène à sa racine (ex. Statistiques → formulaire). Sans
            // cela, `IndexedStack` garde la page empilée ouverte au retour sur l'onglet.
            if (i == tabs.activeIndex) {
              tabs.stackRouterOfIndex(i)?.popUntilRoot();
              return;
            }
            if (tabs.activeIndex == 0 && i != 0 && !await confirmLeaveEstablishmentForm(context, ref)) return;
            if (!context.mounted) return;
            i == _settingsIndex ? context.router.push(const ProfileParentRoute()) : tabs.setActiveIndex(i);
          }

          return Scaffold(
            backgroundColor: WsColor.background,
            body: WsOfflineBanner(
              offlineLabel: 'app.offline'.tr(),
              onBackOnline: () => refreshOnReconnect(ProviderScope.containerOf(context)),
              child: child,
            ),
            bottomNavigationBar: WsTabBar(
              index: tabs.activeIndex,
              onTap: go,
              items: _items,
            ),
          );
        },
      );
  }
}
