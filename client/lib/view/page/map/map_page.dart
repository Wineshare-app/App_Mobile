import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/util/post_actions.dart' show currentAuthUid;
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/view/page/explore/explore_filters_sheet.dart';
import 'package:wineshare/view/page/explore/explore_map.dart';
import 'package:wineshare/view/widget/search_field.dart';

/// Index de l'onglet « Explorer » dans la barre du bas (la bascule « Liste » de la carte y ramène).
const int kExploreTabIndex = 3;

/// Demande la localisation une fois (premier lancement) et renvoie `true` si elle est accordée. Jamais d'exception :
/// un refus, un service coupé ou une erreur donnent une carte sur Paris, sans position.
Future<bool> ensureLocationPermission() async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    return perm == LocationPermission.always || perm == LocationPermission.whileInUse;
  } catch (_) {
    return false;
  }
}

/// Onglet « Carte » : la carte de l'Explorer en plein onglet (mêmes épingles, même recherche et mêmes filtres que la
/// bascule « Carte » d'Explorer). Réservée aux comptes connectés, comme cette bascule. La permission de localisation est
/// demandée ici, à l'ouverture de l'onglet, pour centrer la carte sur la position du téléphone.
class MapPage extends HookConsumerWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = useState(currentAuthUid() != null);
    final filters = ref.watch(exploreFiltersProvider);
    final search = useTextEditingController(text: filters.query);
    // Permission demandée avant d'afficher la carte : `myLocationEnabled` est lu à sa création.
    final located = useFuture(useMemoized(() async {
      if (!loggedIn.value) return false;
      final granted = await ensureLocationPermission();
      if (granted) ref.invalidate(explorePositionProvider);
      return granted;
    }, [loggedIn.value]));

    if (!loggedIn.value) {
      return ColoredBox(
        color: WsColor.feedBackground,
        child: SafeArea(
          child: WsEmptyState(
            icon: WsGlyphs.location,
            title: 'app.map.guest-title'.tr(),
            message: 'app.map.guest-message'.tr(),
            actionLabel: 'app.map.guest-action'.tr(),
            onAction: () async {
              if (await requireLogin(context)) loggedIn.value = true;
            },
          ),
        ),
      );
    }
    if (located.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());

    return ExploreMapView(
      searchField: WsSearchField(
        controller: search,
        hint: 'app.explore.search-hint-map'.tr(),
        onChanged: (v) => ref.read(exploreFiltersProvider.notifier).update((f) => f.copyWith(query: v)),
        onFilters: () => showExploreFiltersSheet(context, ref),
      ),
      // « Liste » : retour à l'onglet Explorer, qui garde la même recherche.
      onList: () => AutoTabsRouter.of(context).setActiveIndex(kExploreTabIndex),
    );
  }
}
