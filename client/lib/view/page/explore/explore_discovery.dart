import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:wineshare/view/widget/salon_widgets.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/view/page/explore/explore_dimens.dart';
import 'package:wineshare/view/page/explore/explore_results.dart';
import 'package:wineshare/view/widget/explore_cards.dart';
import 'package:wineshare/view/widget/secondary_outline_button.dart';

/// Découverte (p-040) : bannière des promotions, dégustations récentes, adresses incontournables,
/// vins les plus recherchés. Chaque bloc se masque s'il est vide.
class ExploreDiscoveryView extends HookConsumerWidget {
  const ExploreDiscoveryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(exploreDiscoveryProvider);
    final city = ref.watch(exploreCityProvider).value;
    final tastingsAsync = ref.watch(latestTastingsProvider);
    final tastings = tastingsAsync.value ?? const <PostModel>[];
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    final banner = d.banner;
    final winesShown = useState(kExploreWinePage);
    final topWines = d.topWines.take(winesShown.value).toList();

    // Base vide : sans ce repli la page reste blanche. Pas pendant le chargement du flux (clignotement).
    if (banner == null && tastings.isEmpty && d.mustSee.isEmpty && d.topWines.isEmpty && tastingsAsync.hasValue) {
      return WsEmptyState(
        icon: WsGlyphs.search,
        title: 'app.explore.discovery-empty.title'.tr(),
        message: 'app.explore.discovery-empty.message'.tr(),
      );
    }

    return ListView(
      padding: EdgeInsets.only(bottom: formatHeight(WsDimens.tabBarHeight)),
      children: [
        if (banner != null) ...[
          Padding(
            padding: hPad,
            child: ExplorePromoBanner(
              imageUrl: banner.imageUrl,
              title: 'app.explore.banner.title'.tr(),
              cityPrefix: 'app.explore.banner.in-city'.tr(),
              city: city,
              subtitle: banner.events + banner.promos == 0 ? null : ExploreLabels.bannerSubtitle(banner.events, banner.promos),
              onTap: () => context.router.root.push(const PromotionsRoute()),
            ),
          ),
          sh(WsDimens.estSectionGap),
        ],
        if (tastings.isNotEmpty)
          ..._section(
            'app.explore.section.tastings'.tr(),
            _Carousel(
              height: ExploreDimens.tastingCardHeight,
              padding: hPad,
              children: [
                for (final p in tastings)
                  ExploreTastingCard(
                    post: p,
                    onTap: p.salonId != null ? () => openSalon(context, ref, p.salonId!) : p.establishmentId.isEmpty ? null : () => context.router.root.push(EstablishmentRoute(id: p.establishmentId)),
                  ),
              ],
            ),
            hPad,
          ),
        if (d.mustSee.isNotEmpty)
          ..._section(
            'app.explore.section.places'.tr(),
            _Carousel(
              height: ExploreDimens.placeCardHeight,
              padding: hPad,
              children: [
                for (final p in d.mustSee)
                  ExplorePlaceCard(
                    establishment: p.e,
                    thumbs: d.thumbs[p.e.id] ?? const [],
                    onTap: () => context.router.root.push(EstablishmentRoute(id: p.e.id)),
                  ),
              ],
            ),
            hPad,
          ),
        if (d.topWines.isNotEmpty)
          ..._section(
            'app.explore.section.wines'.tr(),
            Padding(
              padding: hPad,
              child: Column(children: [
                for (final (i, o) in topWines.indexed) ...[
                  if (i > 0) sh(WsDimens.estBlockGap),
                  Builder(builder: (context) {
                    final price = ExploreLabels.price(o.shown);
                    // Pas de compteur ici : le classement s'auto-entretiendrait (spec § 2.4).
                    return WsWineRow(wine: o.wine, price: price?.amount, priceUnit: price?.unit, onTap: () => openWineOffer(context, o));
                  }),
                ],
                if (topWines.length < d.topWines.length) ...[
                  sh(WsDimens.estBlockGap),
                  ExploreShowMore(onTap: () => winesShown.value += kExploreWinePage),
                ],
              ]),
            ),
            hPad,
          ),
        // Le blog n'a plus d'onglet : porte d'entrée en fin de découverte.
        Padding(padding: hPad, child: SecondaryOutlineButton(text: 'app.explore.blog'.tr(), onTap: () => context.router.root.push(const BlogRoute()))),
        sh(WsDimens.estSectionGap),
      ],
    );
  }

  List<Widget> _section(String title, Widget child, EdgeInsets hPad) => [
        Padding(padding: hPad, child: Text(title, style: WsText.estSection)),
        sh(WsDimens.estBlockGap),
        child,
        sh(WsDimens.estSectionGap),
      ];
}

class _Carousel extends StatelessWidget {
  final double height;
  final EdgeInsets padding;
  final List<Widget> children;
  const _Carousel({required this.height, required this.padding, required this.children});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: formatHeight(height),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: padding,
          itemCount: children.length,
          separatorBuilder: (_, _) => sw(ExploreDimens.carouselGap),
          itemBuilder: (_, i) => children[i],
        ),
      );
}
