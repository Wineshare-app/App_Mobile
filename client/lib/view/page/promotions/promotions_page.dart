import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/view/page/explore/explore_dimens.dart';
import 'package:wineshare/view/widget/explore_cards.dart';

/// Promotions en cours (p-045), ouverte par la bannière d'Explorer. Route racine, lecture invitée,
/// sans tab bar (écart assumé, spec § 1.2).
class PromotionsPage extends ConsumerWidget {
  const PromotionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(exploreDataProvider);
    final promos = ref.watch(activePromotionsProvider);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'app.promotions.title'.tr(), titleStyle: WsText.feedTitle, onBack: () => context.router.pop()),
          sh(WsDimens.evSectionGap),
          Expanded(
            child: data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => WsEmptyState(
                icon: Iconsax.warning_2,
                title: 'app.promotions.error-title'.tr(),
                message: 'app.promotions.error-message'.tr(),
                actionLabel: 'app.explore.retry'.tr(),
                onAction: () => ref.invalidate(exploreDataProvider),
              ),
              data: (_) => promos.isEmpty
                  ? WsEmptyState(icon: Iconsax.discount_shape, title: 'app.promotions.empty-title'.tr(), message: 'app.promotions.empty-message'.tr())
                  : ListView.separated(
                      padding: hPad.copyWith(bottom: formatHeight(WsDimens.estSectionGap)),
                      itemCount: promos.length,
                      separatorBuilder: (_, _) => sh(WsDimens.estSectionGap),
                      itemBuilder: (context, i) => _PromoCard(
                        promo: promos[i].$1,
                        establishment: promos[i].$2,
                        onTap: () => context.router.root.push(PromotionRoute(id: promos[i].$1.promo.id)),
                      ),
                    ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Grande carte de p-045 : image, pastille rouge, titre, lieu, validité.
class _PromoCard extends StatelessWidget {
  final ExplorePromotion promo;
  final EstablishmentModel establishment;
  final VoidCallback onTap;
  const _PromoCard({required this.promo, required this.establishment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = promo.promo;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: WsColor.feedBackground,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.formCardBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(children: [
            SizedBox(
              height: formatHeight(ExploreDimens.promoImage),
              width: double.infinity,
              child: p.image == null
                  ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(Iconsax.discount_shape, color: WsColor.textMuted))
                  : CachedNetworkImage(imageUrl: p.image!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
            ),
            if (p.badge.isNotEmpty)
              Positioned(top: formatHeight(ExploreDimens.redPillInset), right: formatWidth(ExploreDimens.redPillInset), child: ExploreRedPill(p.badge)),
          ]),
          Padding(
            padding: EdgeInsets.all(formatWidth(WsDimens.promoPadding)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.title, style: WsText.display(16, color: WsColor.navy), maxLines: 2, overflow: TextOverflow.ellipsis),
              sh(WsDimens.estMetaGap),
              _line(Iconsax.building, ExploreLabels.place(establishment), WsText.estMeta, WsColor.navy65),
              sh(WsDimens.estMetaGap),
              _line(WsGlyphs.clock, ExploreLabels.validity(promo, withYear: false), WsText.regular(11, color: WsColor.badgeRed), WsColor.badgeRed),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _line(IconData icon, String text, TextStyle style, Color color) => text.isEmpty
      ? const SizedBox.shrink()
      : Row(children: [
          Icon(icon, size: formatWidth(WsDimens.eventMetaIcon), color: color),
          sw(WsDimens.estMetaGap),
          Expanded(child: Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]);
}
