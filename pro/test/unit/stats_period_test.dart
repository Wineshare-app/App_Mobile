import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/util/stats_period.dart';

final _today = DateTime(2026, 9, 23);

void main() {
  group('rangeFor', () {
    test('7 jours : 14 jours de documents d-, période précédente comprise', () {
      final r = rangeFor(StatsPeriod.week, _today);
      expect(r.from, 'd-2026-09-10');
      expect(r.to, 'd-2026-09-23');
    });
    test('30 jours : 60 jours, à cheval sur deux mois', () {
      final r = rangeFor(StatsPeriod.month, _today);
      expect(r.from, 'd-2026-07-26');
      expect(r.to, 'd-2026-09-23');
    });
    test('12 mois : 24 documents m-', () {
      final r = rangeFor(StatsPeriod.year, _today);
      expect(r.from, 'm-2024-10');
      expect(r.to, 'm-2026-09');
    });
  });

  group('buildStats', () {
    test('7 jours : totaux, Interactions, variations et histogramme', () {
      final view = buildStats({
        'd-2026-09-23': {'clicks': 96, 'likes': 5, 'profileViews': 1248},
        'd-2026-09-17': {'eventViews': 3},
        'd-2026-09-16': {'profileViews': 1040}, // période précédente
        'd-2026-09-12': {'clicks': 100}, // période précédente
      }, StatsPeriod.week, _today);

      expect(view.buckets, hasLength(7));
      expect(view.buckets.first.start, DateTime(2026, 9, 17));
      expect(view.buckets.first.value, 3);
      expect(view.buckets.last.start, DateTime(2026, 9, 23));
      expect(view.buckets.last.value, 96 + 5 + 1248);
      expect(view.buckets.where((b) => b.current).map((b) => b.start), [DateTime(2026, 9, 23)]);

      expect(view.totals[StatTile.profileViews], 1248);
      expect(view.totals[StatTile.eventViews], 3);
      expect(view.totals[StatTile.promoViews], 0);
      expect(view.totals[StatTile.directions], 0);
      expect(view.totals[StatTile.reviews], 0);
      expect(view.totals[StatTile.interactions], 1352); // somme de tous les champs

      expect(view.deltas[StatTile.profileViews], 20); // 1248 contre 1040
      expect(view.deltas[StatTile.interactions], 19); // 1352 contre 1140
      expect(view.deltas[StatTile.eventViews], isNull); // aucune base de comparaison

      expect(view.activityTotal, 1352);
      expect(view.activityDelta, 19); // 1352 contre 1140 → 18,6 %
    });

    test('7 jours : itinéraire, avis et interactions', () {
      final view = buildStats({
        'd-2026-09-23': {'directions': 4, 'clicks': 1, 'likes': 2, 'comments': 3},
      }, StatsPeriod.week, _today,
          reviewDates: [DateTime(2026, 9, 23, 9), DateTime(2026, 9, 17), DateTime(2026, 9, 16, 23)]);
      expect(view.totals[StatTile.directions], 4);
      expect(view.totals[StatTile.reviews], 2); // le 16 à 23 h est dans la période précédente
      expect(view.deltas[StatTile.reviews], 100); // 2 contre 1
      expect(view.totals[StatTile.interactions], 12); // 4 + 1 + 2 + 3 + 2 avis
      expect(view.activityTotal, 10); // les avis n'y figurent pas
    });

    test('12 mois : les avis sont comptés par mois entier', () {
      final view = buildStats(const {}, StatsPeriod.year, _today,
          reviewDates: [DateTime(2025, 10, 1), DateTime(2025, 9, 30)]);
      expect(view.totals[StatTile.reviews], 1);
      expect(view.deltas[StatTile.reviews], 0); // 1 contre 1
    });

    test('7 jours : un avis du lendemain de today n\'est pas compté', () {
      final view = buildStats(const {}, StatsPeriod.week, _today, reviewDates: [DateTime(2026, 9, 24)]);
      expect(view.totals[StatTile.reviews], 0);
    });

    test('12 mois : un avis du 1er du mois suivant n\'est pas compté', () {
      final view = buildStats(const {}, StatsPeriod.year, _today, reviewDates: [DateTime(2026, 10, 1)]);
      expect(view.totals[StatTile.reviews], 0);
    });

    test('aucune donnée : tranches à zéro, aucune variation', () {
      final view = buildStats(const {}, StatsPeriod.month, _today);
      expect(view.buckets, hasLength(30));
      expect(view.buckets.every((b) => b.value == 0), isTrue);
      expect(view.buckets.last.current, isTrue);
      expect(view.deltas.values.every((d) => d == null), isTrue);
      expect(view.activityDelta, isNull);
    });

    test('12 mois à cheval sur janvier : mois en cours en dernier, année précédente comparée', () {
      final view = buildStats({
        'm-2026-01': {'clicks': 7},
        'm-2025-02': {'clicks': 3},
        'm-2025-01': {'clicks': 14}, // période précédente (févr. 2024 → janv. 2025)
      }, StatsPeriod.year, DateTime(2026, 1, 15));
      expect(view.buckets.first.start, DateTime(2025, 2));
      expect(view.buckets.last.start, DateTime(2026, 1));
      expect(view.buckets.last.current, isTrue);
      expect(view.totals[StatTile.interactions], 10);
      expect(view.deltas[StatTile.interactions], -29); // 10 contre 14
    });

    test('variation nulle : 0 et « +0% »', () {
      final view = buildStats({
        'd-2026-09-23': {'clicks': 5},
        'd-2026-09-16': {'clicks': 5},
      }, StatsPeriod.week, _today);
      expect(view.deltas[StatTile.interactions], 0);
      expect(formatDelta(view.deltas[StatTile.interactions]!), '+0%');
    });

    test('arrondi au plus proche', () {
      final view = buildStats({
        'd-2026-09-23': {'clicks': 1},
        'd-2026-09-16': {'clicks': 3},
      }, StatsPeriod.week, _today);
      expect(view.deltas[StatTile.interactions], -67);
    });
  });

  test('formatCount : espace fine insécable tous les 3 chiffres', () {
    expect(formatCount(0), '0');
    expect(formatCount(999), '999');
    expect(formatCount(1248), '1 248');
    expect(formatCount(1234567), '1 234 567');
  });

  test('formatDelta : signe toujours visible', () {
    expect(formatDelta(12), '+12%');
    expect(formatDelta(0), '+0%');
    expect(formatDelta(-4), '-4%');
  });
}
