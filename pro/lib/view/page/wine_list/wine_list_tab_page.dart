import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider, myEstablishmentProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/util/quota.dart';
import 'package:wineshare_pro/util/wine_display.dart';
import 'package:wineshare_pro/view/widget/pro_wine_card.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';

/// Onglet « Carte » du shell (p-080 / p-081) : la carte des vins du compte, dans l'ordre choisi par le pro,
/// réordonnable à l'appui long. Au-delà de [kFreeWineDisplay], les vins restent sur la carte mais sont
/// grisés : le client ne les voit pas.
class WineListTabPage extends ConsumerStatefulWidget {
  const WineListTabPage({super.key});

  @override
  ConsumerState<WineListTabPage> createState() => _WineListTabPageState();
}

class _WineListTabPageState extends ConsumerState<WineListTabPage> {
  /// Ordre posé par le dernier glisser, affiché tant que le flux n'a pas réémis : [_orderOf] est
  /// l'émission dont il dérive, toute nouvelle émission le remplace.
  List<WineEntry>? _order, _orderOf;

  EdgeInsets get _hPad => EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

  @override
  Widget build(BuildContext context) {
    final wines = ref.watch(myWineListProvider);
    return SafeArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        sh(12),
        Padding(
          padding: _hPad,
          child: Row(children: [
            Expanded(child: Text('app.wines.title'.tr(), style: WsText.feedTitle)),
            // Sans fiche, rien à quoi rattacher un vin : pas de bouton d'ajout (motif de l'onglet Évènements).
            if (wines.valueOrNull != null) ...[
              IconButton(
                tooltip: 'app.wines.import.title'.tr(),
                icon: Icon(WsGlyphs.documentUpload, color: WsColor.primaryFeed, size: formatWidth(26)),
                onPressed: () => context.router.root.push(const WineImportRoute()),
              ),
              IconButton(
                icon: Icon(WsGlyphs.addCircle, color: WsColor.primaryFeed, size: formatWidth(28)), // « ⊕ » de p-080
                onPressed: () => context.router.root.push(WineFormRoute()),
              ),
            ],
          ]),
        ),
        Expanded(
          child: wines.when(
            loading: _loader,
            error: (_, _) => _error(),
            data: (list) => list == null
                ? WsEmptyState(
                    icon: Iconsax.shop_add,
                    title: 'app.wines.no-establishment.title'.tr(),
                    message: 'app.wines.no-establishment.message'.tr(),
                    actionLabel: 'app.wines.no-establishment.action'.tr(),
                    onAction: () => AutoTabsRouter.of(context).setActiveIndex(0),
                  )
                : _list(list),
          ),
        ),
      ]),
    );
  }

  Widget _list(List<WineEntry> data) {
    final entries = identical(data, _orderOf) ? _order! : data;
    final premium = ref.watch(isPremiumProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: _hPad, child: Text('app.wines.count'.plural(entries.length), style: WsText.formSubtitle)), // style du sous-titre
      Expanded(
        child: entries.isEmpty
            ? WsEmptyState(icon: WsGlyphs.glass, title: 'app.wines.empty.title'.tr(), message: 'app.wines.empty.message'.tr())
            : ReorderableListView.builder(
                // gouttières de p-080 : `eventCardGap` (13), seule gouttière mesurée entre deux cartes.
                padding: _hPad.copyWith(top: formatHeight(WsDimens.eventCardGap), bottom: formatHeight(WsDimens.eventCardGap)),
                itemCount: entries.length,
                onReorder: (from, to) => _reorder(data, entries, from, to),
                itemBuilder: (context, i) {
                  final e = entries[i];
                  final hidden = isHiddenAt(i, premium: premium);
                  return Padding(
                    key: ValueKey(e.id),
                    padding: EdgeInsets.only(bottom: formatHeight(WsDimens.eventCardGap)),
                    child: Column(children: [
                      // Le bandeau fait partie de la 7e carte : il la suit pendant le glisser.
                      if (hidden && i == kFreeWineDisplay) ...[QuotaBanner.wines(), sh(WsDimens.eventCardGap)],
                      ProWineCard(entry: e, hidden: hidden, onTap: () => context.router.root.push(WineFormRoute(entry: e))),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }

  /// Ordre affiché tout de suite, écrit ensuite en un batch ; en cas d'échec, la carte est relue.
  Future<void> _reorder(List<WineEntry> source, List<WineEntry> shown, int from, int to) async {
    if (to == from || to == from + 1) return; // lâché sur place
    final est = ref.read(myEstablishmentProvider).value;
    if (est == null) return;
    final moved = moveItem(shown, from, to);
    setState(() {
      _order = moved;
      _orderOf = source;
    });
    // Capturés avant l'`await` : `ref` est inutilisable si l'onglet est démonté pendant l'écriture.
    final repo = ref.read(wineListRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await repo.reorder(est.id, [for (final e in moved) e.id]);
    } catch (err, st) {
      debugPrint('ordre de la carte non enregistré: $err\n$st');
      if (mounted) setState(() => _order = _orderOf = null);
      container.invalidate(myWineListProvider);
      EasyLoading.showError('utils.error-default'.tr());
    }
  }

  Widget _loader() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: WsColor.primary),
          sh(12),
          Text('utils.loading'.tr(), style: WsText.bodySecondary),
        ]),
      );

  /// La carte dépend de `myEstablishmentProvider` : un seul `invalidate` relit la fiche puis la carte.
  Widget _error() => WsEmptyState(
        icon: Iconsax.warning_2,
        title: 'app.wines.error.title'.tr(),
        message: 'app.wines.error.message'.tr(),
        actionLabel: 'app.wines.error.retry'.tr(),
        onAction: () => ref.invalidate(myEstablishmentProvider),
      );
}
