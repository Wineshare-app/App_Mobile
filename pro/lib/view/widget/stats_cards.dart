import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/util/stats_period.dart';

/// Cartes de l'écran Statistiques (p-109).
abstract final class _S {
  static const double cardRadius = 16;
  static const double cardPadding = 14;
  static const double chartHeight = 100; // hauteur max d'une barre
  static const double barMinHeight = 4; // une tranche à 0 reste visible
  static const double barRadius = 6;
  static const double iconBox = 32;
  static const double iconBoxRadius = 8;
  static const double iconSize = 18;
}

BoxDecoration _cardDecoration() => BoxDecoration(
      border: Border.all(color: WsColor.formCardBorder),
      borderRadius: BorderRadius.circular(r(_S.cardRadius)),
    );

/// Pastille de variation : verte « +12% » (positive ou nulle), rouge « -4% ».
class StatsDeltaPill extends StatelessWidget {
  final int delta;
  const StatsDeltaPill({super.key, required this.delta});

  @override
  Widget build(BuildContext context) {
    final up = delta >= 0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: formatWidth(8), vertical: formatHeight(2)),
      decoration: BoxDecoration(color: up ? WsColor.estChipBg : WsColor.dangerLight, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
      child: Text(formatDelta(delta), style: WsText.medium(11, color: up ? WsColor.primaryFeed : WsColor.danger)),
    );
  }
}

/// Carte « Activité » : histogramme maison (aucune librairie de graphiques n'est installée).
class StatsActivityCard extends StatelessWidget {
  final StatsView view;
  final StatsPeriod period;
  const StatsActivityCard({super.key, required this.view, required this.period});

  @override
  Widget build(BuildContext context) {
    final max = view.buckets.fold(0, (m, b) => b.value > m ? b.value : m);
    final gap = period == StatsPeriod.month ? 2.0 : 6.0; // 30 barres fines
    return Container(
      padding: EdgeInsets.all(formatWidth(_S.cardPadding)),
      decoration: _cardDecoration(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('app.stats.activity'.tr(), style: WsText.regular(13, color: WsColor.postDescription))),
          if (view.activityDelta != null) StatsDeltaPill(delta: view.activityDelta!),
        ]),
        sh(12),
        SizedBox(
          height: formatHeight(_S.chartHeight),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final b in view.buckets)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(gap / 2)),
                  child: Container(
                    height: formatHeight(max == 0 ? _S.barMinHeight : (_S.chartHeight * b.value / max).clamp(_S.barMinHeight, _S.chartHeight)),
                    decoration: BoxDecoration(
                      // Barre inactive = gris des bordures : pas de couleur en dur.
                      color: b.current ? WsColor.primaryFeed : WsColor.border,
                      borderRadius: BorderRadius.circular(r(period == StatsPeriod.month ? 2 : _S.barRadius)), // 2 : 30 barres fines
                    ),
                  ),
                ),
              ),
          ]),
        ),
        sh(8),
        _labels(gap),
      ]),
    );
  }

  /// 7 jours : un jour par barre ; 12 mois : un mois par barre ; 30 jours : 1re, 15e et dernière barre.
  Widget _labels(double gap) {
    final style = WsText.regular(10, color: WsColor.postDescription);
    if (period == StatsPeriod.month) {
      String dm(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
      final b = view.buckets;
      return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final d in [b.first.start, b[14].start, b.last.start]) Text(dm(d), style: style),
      ]);
    }
    return Row(children: [
      for (final b in view.buckets)
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(gap / 2)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                period == StatsPeriod.year ? 'app.stats.months.${b.start.month}'.tr() : 'date.weekday-short.${b.start.weekday}'.tr().toUpperCase(),
                style: style,
              ),
            ),
          ),
        ),
    ]);
  }
}

/// Tuile d'une métrique. Icônes distinctes (décision du 23/09) : la maquette répète l'œil sur les 7.
class StatsTileCard extends StatelessWidget {
  final StatTile tile;
  final int value;
  final int? delta;
  const StatsTileCard({super.key, required this.tile, required this.value, required this.delta});

  static const Map<StatTile, IconData> _icons = {
    StatTile.profileViews: WsGlyphs.eye,
    StatTile.eventViews: WsGlyphs.eye,
    StatTile.promoViews: WsGlyphs.eye,
    StatTile.interactions: Iconsax.flash_1,
    StatTile.directions: Iconsax.routing,
    StatTile.reviews: WsGlyphs.star,
  };

  static const Map<StatTile, String> _labels = {
    StatTile.profileViews: 'profile-views',
    StatTile.eventViews: 'event-views',
    StatTile.promoViews: 'promo-views',
    StatTile.interactions: 'interactions',
    StatTile.directions: 'directions',
    StatTile.reviews: 'reviews',
  };

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(formatWidth(_S.cardPadding)),
        decoration: _cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: formatWidth(_S.iconBox),
              height: formatWidth(_S.iconBox),
              decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(_S.iconBoxRadius))),
              child: Icon(_icons[tile], size: formatWidth(_S.iconSize), color: WsColor.white),
            ),
            const Spacer(),
            if (delta != null) StatsDeltaPill(delta: delta!),
          ]),
          sh(14),
          Text(formatCount(value), style: WsText.bold(18, color: WsColor.navy)),
          sh(2),
          Text('app.stats.tiles.${_labels[tile]}'.tr(), style: WsText.regular(14, color: WsColor.postDescription), maxLines: 1, overflow: TextOverflow.ellipsis), // ≈ 14 (spec §6.2)
        ]),
      );
}
