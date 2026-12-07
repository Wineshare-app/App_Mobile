import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart' hide GoogleMapController;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/provider/salon_provider.dart';
import 'package:wineshare/view/widget/salon_widgets.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/util/map_markers.dart';
import 'package:wineshare/view/page/explore/explore_dimens.dart';
import 'package:wineshare/view/widget/explore_cards.dart';

const LatLng _paris = LatLng(48.8566, 2.3522);

/// Carte (p-044) : épingles des établissements du résultat, barre de recherche et bascule
/// flottantes, carte de l'établissement sélectionné en bas. Sans clé Maps, la carte reste grise ;
/// le reste marche.
class ExploreMapView extends HookConsumerWidget {
  final Widget searchField;
  final VoidCallback onList;
  const ExploreMapView({super.key, required this.searchField, required this.onList});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(exploreResultsProvider);
    final pos = ref.watch(explorePositionProvider).value;
    final pins = mapPlaces(r.places);
    // Un salon terminé quitte la carte.
    final salons = (ref.watch(salonsProvider).valueOrNull ?? const <SalonModel>[])
        .where((s) => s.lat != null && s.lng != null && s.status(DateTime.now()) != SalonStatus.past)
        .toList();
    final focus = mapFocus(query: ref.watch(exploreFiltersProvider.select((f) => f.query)), pos: pos);
    final selectedId = useState<String?>(null);
    final selected = pins.where((p) => p.e.id == selectedId.value).firstOrNull ?? pins.firstOrNull;
    final controller = useRef<GoogleMapController?>(null);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final icons = useFuture(useMemoized(() => _icons(dpr), [dpr])).data;
    final located = useFuture(useMemoized(_locationGranted)).data ?? false;
    final pinsKey = pins.map((p) => p.e.id).join(',');
    useEffect(() {
      _fit(controller.value, pins, pos, focus);
      return null;
    }, [pinsKey, focus]);

    final hPad = formatWidth(WsDimens.hPadding);
    // Zone utile de la carte entre les éléments flottants : le logo Google, que les conditions de
    // Google Maps interdisent de masquer, reste au-dessus de la carte du bas, et le cadrage évite
    // de poser une épingle sous la barre de recherche.
    final mapPadding = EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top +
          formatHeight(WsDimens.estBlockGap) +
          formatHeight(WsDimens.searchField) +
          formatHeight(WsDimens.evSectionGap) +
          formatHeight(ExploreDimens.toggleHeight),
      bottom: formatHeight(ExploreDimens.mapCardInset) + formatWidth(ExploreDimens.resultThumb) + 2 * formatWidth(WsDimens.winePadding) + formatHeight(ExploreDimens.mapLogoGap),
    );
    return Stack(children: [
      GoogleMap(
        initialCameraPosition: CameraPosition(target: _start(pins, pos, focus), zoom: 12),
        padding: mapPadding,
        markers: {
          for (final s in salons)
            Marker(
              markerId: MarkerId('salon-${s.id}'),
              position: LatLng(s.lat!, s.lng!),
              zIndexInt: 3,
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
              onTap: () => showSalonSheet(context, s),
            ),
          for (final p in pins)
            Marker(
              markerId: MarkerId(p.e.id),
              position: LatLng(p.e.lat!, p.e.lng!),
              anchor: const Offset(.5, 1),
              zIndexInt: pinZIndex(premium: p.e.premium, selected: p.e.id == selected?.e.id),
              // Repli avant le chargement des icônes : pas de teinte grise, les non-abonnés restent azur.
              icon: icons?['${p.e.premium}-${p.e.id == selected?.e.id}'] ??
                  BitmapDescriptor.defaultMarkerWithHue(p.e.premium ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueAzure),
              onTap: () => selectedId.value = p.e.id,
            ),
        },
        myLocationEnabled: located,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
        onMapCreated: (c) {
          controller.value = c;
          _fit(c, pins, pos, focus);
        },
      ),
      SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: Column(children: [
            sh(WsDimens.estBlockGap),
            searchField,
            sh(WsDimens.evSectionGap),
            ExploreViewToggle(
              map: true,
              floating: true,
              listLabel: 'app.explore.view.list'.tr(),
              mapLabel: 'app.explore.view.map'.tr(),
              onChanged: (map) => map ? null : onList(),
            ),
          ]),
        ),
      ),
      Positioned(
        left: hPad,
        right: hPad,
        bottom: formatHeight(ExploreDimens.mapCardInset),
        child: selected == null
            ? const _EmptyCard()
            : ExploreEstablishmentCard(
                establishment: selected.e,
                meta: ExploreLabels.distanceOpenUntil(selected, DateTime.now()),
                partnerLabel: 'app.establishment.partner'.tr(),
                showTags: false,
                floating: true,
                onTap: () => context.router.root.push(EstablishmentRoute(id: selected.e.id)),
              ),
      ),
    ]);
  }

  static Future<Map<String, BitmapDescriptor>> _icons(double dpr) async => {
        for (final premium in const [true, false])
          for (final selected in const [true, false]) '$premium-$selected': await ExplorePins.of(premium: premium, selected: selected, dpr: dpr),
      };

  static Future<bool> _locationGranted() async {
    try {
      final p = await Geolocator.checkPermission();
      return p == LocationPermission.always || p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  static LatLng _start(List<PlaceHit> pins, (double, double)? pos, (double, double)? focus) =>
      focus != null ? LatLng(focus.$1, focus.$2) : pins.isNotEmpty ? LatLng(pins.first.e.lat!, pins.first.e.lng!) : (pos == null ? _paris : LatLng(pos.$1, pos.$2));

  /// Position du téléphone (recherche vide) en zoom 12 ; sinon emprise des épingles (marge 60) ; une seule
  /// épingle, zoom 14 ; aucune, la position ou Paris en zoom 12.
  static Future<void> _fit(GoogleMapController? c, List<PlaceHit> pins, (double, double)? pos, (double, double)? focus) async {
    if (c == null) return;
    final b = boundsOf([for (final p in pins) (p.e.lat!, p.e.lng!)]);
    try {
      if (focus != null) {
        await c.animateCamera(CameraUpdate.newLatLngZoom(LatLng(focus.$1, focus.$2), 12));
      } else if (b == null) {
        await c.animateCamera(CameraUpdate.newLatLngZoom(pos == null ? _paris : LatLng(pos.$1, pos.$2), 12));
      } else if (b.south == b.north && b.west == b.east) {
        await c.animateCamera(CameraUpdate.newLatLngZoom(LatLng(b.south, b.west), 14));
      } else {
        await c.animateCamera(CameraUpdate.newLatLngBounds(
          LatLngBounds(southwest: LatLng(b.south, b.west), northeast: LatLng(b.north, b.east)),
          formatWidth(ExploreDimens.mapBoundsPadding),
        ));
      }
    } catch (e) {
      // Android refuse newLatLngBounds tant que la carte n'a pas de taille : la caméra reste au départ.
      debugPrint('carte — cadrage impossible: $e');
    }
  }
}

/// « Aucun résultat… » posé sur la carte (mêmes textes que p-078).
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(formatWidth(WsDimens.promoPadding)),
        decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('app.explore.empty-title'.tr(), style: WsText.display(16, color: WsColor.navy)),
          sh(4),
          Text('app.explore.empty-message'.tr(), style: WsText.estMeta),
        ]),
      );
}
