import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/consts/app_consts.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/view/widget/explore_cards.dart';

/// Fiche promotion (p-046). Route racine `promotion/:id`, lecture invitée.
class PromotionPage extends ConsumerWidget {
  final String id;
  const PromotionPage({super.key, @PathParam('id') required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(promotionDetailProvider(id));
    return detail.when(
      loading: () => const _Shell(child: Center(child: CircularProgressIndicator())),
      error: (_, _) => _Shell(
        child: WsEmptyState(
          icon: Iconsax.warning_2,
          title: 'app.promotions.error-title'.tr(),
          message: 'app.promotions.error-message'.tr(),
          actionLabel: 'app.explore.retry'.tr(),
          onAction: () => ref.invalidate(promotionDetailProvider(id)),
        ),
      ),
      data: (d) => d == null
          ? _Shell(child: WsEmptyState(icon: Iconsax.discount_shape, title: 'app.promotions.unavailable-title'.tr(), message: 'app.promotions.unavailable-message'.tr()))
          : _Detail(promo: d.$1, establishment: d.$2),
    );
  }
}

/// Écran nu (chargement, erreur, indisponible) : même fond et un retour.
class _Shell extends StatelessWidget {
  final Widget child;
  const _Shell({required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(icon: const Icon(WsGlyphs.chevronLeft, color: WsColor.navy), onPressed: () => context.router.pop()),
            ),
            Expanded(child: child),
          ]),
        ),
      );
}

class _Detail extends HookConsumerWidget {
  final ExplorePromotion promo;
  final EstablishmentModel? establishment;
  const _Detail({required this.promo, this.establishment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = promo.promo;
    final stats = ref.read(statsRecorderProvider);
    // Mesure d'audience : une fois par fiche montée ; le serveur rattache la promo à son établissement.
    useEffect(() {
      stats.record(StatMetric.promoView, p.id);
      return null;
    }, [p.id]);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    final validity = ExploreLabels.validity(promo, withYear: true);
    final minPurchase = ExploreLabels.minPurchase(p.minPurchase);

    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: CustomScrollView(slivers: [
        WsHeroHeader(
          imageUrl: p.image,
          onBack: () => context.router.pop(),
          badge: p.badge.isEmpty ? null : ExploreRedPill(p.badge),
          actions: [WsHeroButton.share(onTap: _share)],
        ),
        SliverPadding(
          padding: hPad.copyWith(top: formatHeight(WsDimens.estSectionGap), bottom: formatHeight(WsDimens.estSectionGap)),
          sliver: SliverList.list(children: [
            Text(p.title, style: WsText.display(20, color: WsColor.primaryFeed)),
            if (p.description.isNotEmpty) ...[
              sh(WsDimens.estSectionGap),
              WsExpandableText(p.description, style: WsText.estDescription, linkStyle: WsText.estReadMore, readMoreLabel: 'app.promotions.read-more'.tr(), maxLines: 3),
            ],
            if (minPurchase.isNotEmpty) ...[
              sh(WsDimens.estSectionGap),
              Row(children: [
                Icon(Iconsax.discount_shape, size: formatWidth(WsDimens.eventMetaIcon), color: WsColor.navy65),
                sw(WsDimens.eventMetaIconGap),
                Expanded(child: Text(minPurchase, style: WsText.regular(13, color: WsColor.navy65))),
              ]),
            ],
            if (validity.isNotEmpty) ...[
              sh(WsDimens.estSectionGap),
              Row(children: [
                Icon(WsGlyphs.clock, size: formatWidth(WsDimens.eventMetaIcon), color: WsColor.badgeRed),
                sw(WsDimens.eventMetaIconGap),
                Expanded(child: Text(validity, style: WsText.regular(13, color: WsColor.badgeRed))),
              ]),
            ],
          ]),
        ),
      ]),
      bottomNavigationBar: establishment == null ? null : _bottomBar(context, establishment!),
    );
  }

  Widget _bottomBar(BuildContext context, EstablishmentModel e) => Container(
        decoration: const BoxDecoration(
          color: WsColor.white,
          boxShadow: [BoxShadow(color: WsColor.bottomBarShadow, blurRadius: 12, offset: Offset(0, -4))],
        ),
        padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBottomBarPaddingTop), formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBottomBarPaddingTop)),
        child: SafeArea(
          top: false,
          child: Button(
            text: 'app.promotions.see-place'.tr(),
            themeName: UiThemeKeys.buttonPrimary,
            height: formatHeight(WsDimens.publishButtonHeight),
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            buttonTextStyle: WsText.publishButton,
            onTap: () => context.router.root.push(EstablishmentRoute(id: e.id)),
          ),
        ),
      );

  Future<void> _share() async {
    final place = establishment?.name ?? '';
    try {
      await SharePlus.instance.share(ShareParams(
        text: 'app.promotions.share-text'.tr(namedArgs: {'title': promo.promo.title, 'place': place, 'url': '$kShareBaseUrl/promotions/${promo.promo.id}'}),
      ));
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }
}
