import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/search_gateway.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/view/page/explore/explore_dimens.dart';
import 'package:wineshare/view/widget/explore_cards.dart';
import 'package:wineshare/view/widget/secondary_outline_button.dart';
import 'package:wineshare/view/widget/suggest_establishment_sheet.dart';

/// Un résultat de la recherche en cours vient d'être ouvert : évènement de clic pour le tableau de bord
/// Analytics d'Algolia. Sans texte cherché, ou si les évènements sont coupés, la passerelle l'ignore.
void _reportClick(WidgetRef ref, String index, String objectId) => unawaited(
      ref.read(searchGatewayProvider).clicked(index: index, query: ref.read(exploreFiltersProvider).query, objectId: objectId),
    );

/// Résultats en liste (p-042 vins, p-043 établissements, p-078 vide).
class ExploreResultsView extends HookConsumerWidget {
  final int tab;
  final ValueChanged<int> onTab;
  /// `null` = bascule vers la carte indisponible.
  final VoidCallback? onMap;
  const ExploreResultsView({super.key, required this.tab, required this.onTab, this.onMap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(exploreResultsProvider);
    final total = tab == 0 ? r.wines.length : r.places.length;
    // Vins affichés : retour à une page quand la recherche, un filtre ou l'onglet change.
    final shown = useState(kExploreWinePage);
    ref.listen(exploreFiltersProvider, (_, _) => shown.value = kExploreWinePage);
    useEffect(() {
      shown.value = kExploreWinePage;
      return null;
    }, [tab]);
    final count = tab == 0 ? min(total, shown.value) : total;
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

    return Column(children: [
      Padding(
        padding: hPad,
        child: WsSectionTabs(
          labels: ['app.explore.tabs.wines'.tr(), 'app.explore.tabs.places'.tr()],
          index: tab,
          onChanged: onTab,
          style: WsSectionTabsStyle.profile,
        ),
      ),
      sh(WsDimens.evSectionGap),
      Padding(
        padding: hPad,
        child: Row(children: [
          ExploreViewToggle(
            map: false,
            listLabel: 'app.explore.view.list'.tr(),
            mapLabel: 'app.explore.view.map'.tr(),
            onChanged: (map) => map ? onMap?.call() : null,
          ),
          sw(WsDimens.estBlockGap),
          Expanded(
            child: Text(ExploreLabels.results(total), style: WsText.formSubtitle, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ]),
      ),
      sh(WsDimens.evSectionGap),
      Expanded(
        child: total == 0
            ? const ExploreEmptyResults()
            : ListView.separated(
                padding: hPad.copyWith(bottom: formatHeight(WsDimens.tabBarHeight)),
                itemCount: count + (count < total ? 1 : 0),
                separatorBuilder: (_, _) => sh(WsDimens.estBlockGap),
                itemBuilder: (context, i) => i == count
                    ? ExploreShowMore(onTap: () => shown.value += kExploreWinePage)
                    : tab == 0
                        ? _wine(context, ref, r.wines[i])
                        : _place(context, ref, r.places[i]),
              ),
      ),
    ]);
  }

  Widget _wine(BuildContext context, WidgetRef ref, WineOffer o) {
    final price = ExploreLabels.price(o.shown);
    return ExploreWineCard(
      offer: o,
      price: price?.amount,
      priceUnit: price?.unit,
      availableAt: ExploreLabels.availableAt(o),
      onTap: () {
        ref.read(wineSearchCounterProvider).record(o.wine.id);
        _reportClick(ref, kWinesIndex, o.wine.id);
        openWineOffer(context, o);
      },
    );
  }

  Widget _place(BuildContext context, WidgetRef ref, PlaceHit p) => ExploreEstablishmentCard(
        establishment: p.e,
        meta: ExploreLabels.distanceCity(p),
        partnerLabel: 'app.establishment.partner'.tr(),
        typeLabel: ExploreLabels.type(p.e.type),
        onTap: () {
          _reportClick(ref, kEstablishmentsIndex, p.e.id);
          context.router.root.push(EstablishmentRoute(id: p.e.id));
        },
      );
}

/// Bouton « Afficher plus » sous une liste de vins (même style que « Voir les N vins » de la fiche).
class ExploreShowMore extends StatelessWidget {
  final VoidCallback onTap;
  const ExploreShowMore({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => SecondaryOutlineButton(text: 'app.explore.show-more'.tr(), onTap: onTap);
}

/// État vide de p-078, partagé avec la carte.
class ExploreEmptyResults extends StatelessWidget {
  const ExploreEmptyResults({super.key});

  @override
  Widget build(BuildContext context) => WsEmptyState(
        icon: WsGlyphs.emojiSad, title: 'app.explore.empty-title'.tr(), message: 'app.explore.empty-message'.tr(),
        // Lieu introuvable : le proposer à l'équipe plutôt que de s'arrêter là.
        actionLabel: 'app.suggest.link'.tr(), onAction: () => showSuggestEstablishmentSheet(context),
      );
}

/// « Recherche par vin redirigeant vers un établissement le proposant à la carte » (CDC p.8) :
/// un seul lieu → sa fiche ; plusieurs → la feuille « Où le trouver ? ».
Future<void> openWineOffer(BuildContext context, WineOffer o) async {
  if (o.places.length == 1) {
    await context.router.root.push(EstablishmentRoute(id: o.shown.place.e.id));
    return;
  }
  // `showWsBottomSheet` ne fait pas défiler son contenu : la liste défile elle-même, bornée à 60 %
  // de l'écran (un vin courant peut être à la carte de dizaines d'établissements).
  await showWsBottomSheet<void>(
    context,
    title: 'app.explore.places-title'.tr(),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .6),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: o.places.length,
        separatorBuilder: (_, _) => Divider(height: formatHeight(WsDimens.estSectionGap), color: WsColor.border),
        itemBuilder: (_, i) => _PlaceRow(place: o.places[i]),
      ),
    ),
  );
}

class _PlaceRow extends StatelessWidget {
  final WinePlace place;
  const _PlaceRow({required this.place});

  @override
  Widget build(BuildContext context) {
    final price = ExploreLabels.price(place);
    final meta = [
      if (place.place.distanceMeters != null) formatDistance(place.place.distanceMeters!),
      if (price != null) '${price.amount} ${price.unit}',
    ].join(' · ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        final router = context.router.root;
        Navigator.of(context).pop();
        router.push(EstablishmentRoute(id: place.place.e.id));
      },
      child: Row(children: [
        // Photo de l'établissement, comme dans la liste des lieux.
        ClipRRect(
          borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
          child: SizedBox(
            width: formatWidth(ExploreDimens.resultThumb),
            height: formatWidth(ExploreDimens.resultThumb),
            child: place.place.e.thumbnailUrl == null
                ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.location, color: WsColor.textMuted))
                : CachedNetworkImage(imageUrl: place.place.e.thumbnailUrl!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
          ),
        ),
        sw(WsDimens.wineTextGap),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(place.place.e.name, style: WsText.wineName, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (meta.isNotEmpty) Text(meta, style: WsText.estMeta, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        Icon(WsGlyphs.chevronRight, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.navy65),
      ]),
    );
  }
}
