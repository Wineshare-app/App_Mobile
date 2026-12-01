import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/provider/stats_provider.dart';
import 'package:wineshare_pro/util/stats_period.dart';
import 'package:wineshare_pro/view/widget/est_form_shells.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';
import 'package:wineshare_pro/view/widget/stats_cards.dart';

/// Statistiques (p-109), empilées DANS l'onglet Établissement : la maquette garde la barre
/// d'onglets, contrairement à l'aperçu p-096. Le formulaire reste monté dessous, donc une saisie
/// en cours survit à l'aller-retour, sans modale p-095.
class EstablishmentStatsPage extends ConsumerStatefulWidget {
  const EstablishmentStatsPage({super.key});

  @override
  ConsumerState<EstablishmentStatsPage> createState() => _EstablishmentStatsPageState();
}

class _EstablishmentStatsPageState extends ConsumerState<EstablishmentStatsPage> {
  StatsPeriod _period = StatsPeriod.week;

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(myEstablishmentProvider).value?.name;
    final stats = ref.watch(statsProvider(_period));
    final premium = ref.watch(isPremiumProvider);
    final hPad = formatWidth(WsDimens.hPadding);
    // Fond peint ici : la page du formulaire n'a pas de Scaffold, on la verrait pendant la transition.
    return ColoredBox(
      color: WsColor.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, formatHeight(4), hPad, formatHeight(WsDimens.estSectionGap)),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(WsGlyphs.chevronLeft, color: WsColor.navy, size: formatWidth(WsDimens.proHeaderIcon)),
                onPressed: () => context.router.pop(),
              ),
            ),
            sh(8),
            Text('app.stats.title'.tr(), style: WsText.display(28, color: WsColor.primaryFeed)),
            if (name != null) ...[
              sh(4),
              // taille 15
              Text.rich(TextSpan(children: [
                TextSpan(text: name, style: WsText.medium(15, color: WsColor.navy)),
                TextSpan(text: 'app.stats.subtitle'.tr(), style: WsText.regular(15, color: WsColor.navy)),
              ])),
            ],
            sh(20),
            EstSegmented(
              labels: [for (final p in StatsPeriod.values) 'app.stats.periods.${p.name}'.tr()],
              activeIndex: _period.index,
              onChanged: (i) => setState(() => _period = StatsPeriod.values[i]),
              height: 35,
              inset: 0,
              radius: 12,
            ),
            sh(WsDimens.estSectionGap),
            stats.when(
              loading: () => Padding(
                padding: EdgeInsets.only(top: formatHeight(48)),
                child: const Center(child: CircularProgressIndicator(color: WsColor.primaryFeed)),
              ),
              error: (e, st) {
                debugPrint('statistiques illisibles (règles stats ?): $e\n$st');
                return WsEmptyState(
                  icon: Iconsax.warning_2,
                  title: 'app.stats.error.title'.tr(),
                  message: 'app.stats.error.message'.tr(),
                  actionLabel: 'app.stats.error.retry'.tr(),
                  onAction: () {
                    // L'échec peut venir de la fiche elle-même : ne la relire que dans ce cas, sinon
                    // la saisie du formulaire, montée dessous, serait rechargée.
                    if (ref.read(myEstablishmentProvider).hasError) ref.invalidate(myEstablishmentProvider);
                    ref.invalidate(establishmentReviewsProvider);
                    ref.invalidate(statsProvider(_period));
                  },
                );
              },
              data: (view) => view == null
                  ? WsEmptyState(
                      icon: Iconsax.shop,
                      title: 'app.stats.no-establishment.title'.tr(),
                      message: 'app.stats.no-establishment.message'.tr(),
                    )
                  : _Body(view: view, period: _period, premium: premium),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final StatsView view;
  final StatsPeriod period;

  /// Un compte gratuit ne voit ni les tuiles de [kPremiumStatTiles] ni la carte « Activité » : un bloc verrouillé les remplace.
  final bool premium;
  const _Body({required this.view, required this.period, required this.premium});

  @override
  Widget build(BuildContext context) {
    final gap = formatWidth(12);
    final tiles = [for (final t in StatTile.values) if (premium || !kPremiumStatTiles.contains(t)) t];
    Widget tile(StatTile t) => StatsTileCard(tile: t, value: view.totals[t]!, delta: view.deltas[t]);
    return Column(children: [
      if (premium) StatsActivityCard(view: view, period: period),
      for (var i = 0; i < tiles.length; i += 2) ...[
        if (premium || i > 0) sh(12),
        Row(children: [
          Expanded(child: tile(tiles[i])),
          SizedBox(width: gap),
          // Compte gratuit : 5 tuiles, la dernière (Avis) seule sur sa ligne ; abonné : 6 tuiles, 3 lignes pleines.
          Expanded(child: i + 1 < tiles.length ? tile(tiles[i + 1]) : const SizedBox.shrink()),
        ]),
      ],
      if (!premium) ...[sh(12), QuotaBanner.stats()],
    ]);
  }
}
