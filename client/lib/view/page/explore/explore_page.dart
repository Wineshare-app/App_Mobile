import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/view/page/explore/explore_discovery.dart';
import 'package:wineshare/view/page/explore/explore_filters_sheet.dart';
import 'package:wineshare/view/page/explore/explore_map.dart';
import 'package:wineshare/view/page/explore/explore_results.dart';
import 'package:wineshare/view/widget/search_field.dart';

/// Onglet « Explorer » (spec § 3) : découverte (p-040) tant que rien n'est cherché ni filtré,
/// résultats en liste (p-042 / p-043 / p-078) sinon, ou carte (p-044) via la bascule.
class ExplorePage extends HookConsumerWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useState(0);
    final map = useState(false);
    final filters = ref.watch(exploreFiltersProvider);
    final search = useTextEditingController(text: filters.query);
    final data = ref.watch(exploreDataProvider);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    final searching = filters.query.trim().isNotEmpty || filters.hasSheetFilters;
    WsSearchField field(String hint) => WsSearchField(
          controller: search,
          hint: hint,
          onChanged: (v) => ref.read(exploreFiltersProvider.notifier).update((f) => f.copyWith(query: v)),
          onFilters: () => showExploreFiltersSheet(context, ref),
        );

    // Carte (p-044) : même requête vide, elle montre tous les établissements filtrés.
    if (map.value) {
      return ExploreMapView(searchField: field('app.explore.search-hint-map'.tr()), onList: () => map.value = false);
    }

    // Toute la page sur le fond crème du fil et de la fiche (le shell reste sur `background`).
    // Les cartes gardent `postSurface` par-dessus, comme les publications du fil.
    return ColoredBox(
      color: WsColor.feedBackground,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'app.tabs.explore'.tr(), titleStyle: WsText.feedTitle, showBack: false),
          sh(WsDimens.evSectionGap),
          Padding(padding: hPad, child: field('app.explore.search-hint'.tr())),
          sh(WsDimens.evSectionGap),
          Expanded(
            child: data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => WsEmptyState(
                icon: Iconsax.warning_2,
                title: 'app.explore.error-title'.tr(),
                message: 'app.explore.error-message'.tr(),
                actionLabel: 'app.explore.retry'.tr(),
                onAction: () => ref.invalidate(exploreDataProvider),
              ),
              data: (_) => searching
                  ? ExploreResultsView(tab: tab.value, onTab: (i) => tab.value = i, onMap: () async {
                    if (await requireLogin(context)) map.value = true;
                  })
                  : const ExploreDiscoveryView(),
            ),
          ),
        ]),
      ),
    );
  }
}
