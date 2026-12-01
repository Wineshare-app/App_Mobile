import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/util/wine_price.dart';

/// La carte des vins d'un établissement en entier (« Voir les N vins » de la fiche). Route racine
/// `establishment/:id/wines`, lecture invitée. Aucune maquette ne la dessine : elle reprend l'en-tête des pages
/// secondaires et les mêmes lignes que l'aperçu de la fiche.
///
/// Elle montre ce que la fiche a chargé (`establishmentDetailProvider`, déjà en mémoire, donc sans nouvelle lecture) :
/// toute la carte, dans l'ordre du pro, pour un établissement Premium ; ses 5 premiers vins sinon (CDC : « l'affichage est
/// limité s'il n'est pas un établissement partenaire », décision du 23/09 : un partenaire non Premium reste plafonné).
class WineListPage extends ConsumerWidget {
  final String id;
  const WineListPage({super.key, @PathParam('id') required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(establishmentDetailProvider(id));
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'app.establishment.wines-title'.tr(), titleStyle: WsText.feedTitle, onBack: () => context.router.pop()),
          sh(12),
          Expanded(
            child: detail.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => WsEmptyState(
                icon: Iconsax.warning_2,
                title: 'app.establishment.error-title'.tr(),
                message: 'app.establishment.error-message'.tr(),
                actionLabel: 'app.feed.retry'.tr(),
                onAction: () => ref.invalidate(establishmentDetailProvider(id)),
              ),
              data: (d) {
                if (d == null) {
                  return WsEmptyState(icon: Iconsax.shop_remove, title: 'app.establishment.unavailable-title'.tr(), message: 'app.establishment.unavailable-message'.tr());
                }
                if (d.wines.isEmpty) return Center(child: Text('app.establishment.wines-empty'.tr(), style: WsText.estMeta));
                return Column(children: [
                  if (!d.establishment.premium)
                    Padding(
                      padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), 0, formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBlockGap)),
                      child: Align(alignment: Alignment.centerLeft, child: Text('app.establishment.wines-notice'.tr(), style: WsText.estMeta)),
                    ),
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), 0, formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estSectionGap)),
                      itemCount: d.wines.length,
                      separatorBuilder: (_, _) => sh(WsDimens.estBlockGap),
                      itemBuilder: (_, i) => _row(d.wines[i]),
                    ),
                  ),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }

  /// Même règle de prix que l'aperçu de la fiche : le verre d'abord, sinon la bouteille, rien si aucun prix.
  Widget _row(WineModel w) {
    final p = displayPrice(glass: w.glassPrice, bottle: w.bottlePrice);
    return WsWineRow(
      wine: w,
      price: p == null ? null : formatEuros(p.amount),
      priceUnit: p == null ? null : (p.glass ? 'app.establishment.price-glass' : 'app.establishment.price-bottle').tr(),
    );
  }
}
