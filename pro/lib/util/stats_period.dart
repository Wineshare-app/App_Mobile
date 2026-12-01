/// Statistiques pro (p-109) — calcul pur, sans Firebase ni traduction, testé par
/// `test/unit/stats_period_test.dart`. Noms de champs EXACTS du serveur
/// (`WineShare-server/functions/src/stats/stats_keys.ts`).
library;

/// Périodes du sélecteur p-109.
enum StatsPeriod {
  week(7),
  month(30),
  year(12);

  final int bucketCount;
  const StatsPeriod(this.bucketCount);
}

/// Champs stockés sous establishments/{id}/stats/{d-YYYY-MM-DD | m-YYYY-MM}.
abstract final class StatField {
  static const profileViews = 'profileViews';
  static const clicks = 'clicks';
  static const eventViews = 'eventViews';
  static const promoViews = 'promoViews';
  static const likes = 'likes';
  static const comments = 'comments';
  static const directions = 'directions';
  static const all = [profileViews, clicks, eventViews, promoViews, likes, comments, directions];
}

/// Tuiles de p-109, dans l'ordre de la maquette. `interactions` et `reviews` sont calculées, jamais stockées.
enum StatTile { profileViews, eventViews, promoViews, interactions, directions, reviews }

/// Tuiles réservées aux comptes Premium : la tuile « Toutes les interactions » et la carte « Activité » sont
/// réservées au Premium. Seul l'affichage est filtré, les compteurs restent lus et calculés comme avant.
const Set<StatTile> kPremiumStatTiles = {StatTile.interactions};

/// Une barre de l'histogramme « Activité » : un jour, ou un mois pour « 12 mois ».
class StatsBucket {
  final DateTime start;
  final int value;
  final bool current;
  const StatsBucket({required this.start, required this.value, required this.current});
}

class StatsView {
  /// Période en cours, de la tranche la plus ancienne à la plus récente (la tranche en cours).
  final List<StatsBucket> buckets;
  final Map<StatTile, int> totals;

  /// Variation en % contre la période précédente, `null` quand celle-ci vaut 0 (aucune base).
  final Map<StatTile, int?> deltas;
  final int activityTotal;
  final int? activityDelta;
  const StatsView({required this.buckets, required this.totals, required this.deltas, required this.activityTotal, required this.activityDelta});
}

String _two(int n) => n.toString().padLeft(2, '0');
String _dayId(DateTime d) => 'd-${d.year}-${_two(d.month)}-${_two(d.day)}';
String _monthId(DateTime d) => 'm-${d.year}-${_two(d.month)}';

/// Début des tranches de la période décalée de `offset` tranches, de la plus ancienne à la plus récente.
/// `DateTime(y, m, d - i)` plutôt qu'une `Duration` : un changement d'heure ne décale pas le jour.
List<DateTime> _starts(StatsPeriod period, DateTime today, int offset) => [
      for (var i = period.bucketCount - 1 + offset; i >= offset; i--)
        period == StatsPeriod.year ? DateTime(today.year, today.month - i) : DateTime(today.year, today.month, today.day - i),
    ];

String _idOf(StatsPeriod period, DateTime start) => period == StatsPeriod.year ? _monthId(start) : _dayId(start);

/// Identifiants des documents à lire : période en cours ET précédente (pour les variations).
/// Les `d-` et les `m-` ne se chevauchent pas dans l'ordre lexicographique (`d` < `m`).
({String from, String to}) rangeFor(StatsPeriod period, DateTime today) =>
    (from: _idOf(period, _starts(period, today, period.bucketCount).first), to: _idOf(period, today));

int? _delta(int current, int previous) => previous == 0 ? null : ((current - previous) * 100 / previous).round();

// « Aujourd'hui » se lit dans le fuseau de l'appareil (Europe/Paris), celui des jours écrits par le serveur.
StatsView buildStats(Map<String, Map<String, int>> docs, StatsPeriod period, DateTime today, {List<DateTime> reviewDates = const []}) {
  final current = _starts(period, today, 0);
  final previous = _starts(period, today, period.bucketCount);

  int field(DateTime start, String f) => docs[_idOf(period, start)]?[f] ?? 0;
  int activity(DateTime start) => StatField.all.fold(0, (sum, f) => sum + field(start, f));
  Map<String, int> sums(List<DateTime> starts) => {
        for (final f in StatField.all) f: starts.fold(0, (sum, s) => sum + field(s, f)),
      };

  // Fenêtre en cours : [début, fin) avec fin = lendemain (jours) ou 1er du mois suivant (12 mois) ; la précédente la précède.
  final end = period == StatsPeriod.year ? DateTime(today.year, today.month + 1) : DateTime(today.year, today.month, today.day + 1);
  int reviewsIn(DateTime from, DateTime to) => reviewDates.where((d) => !d.isBefore(from) && d.isBefore(to)).length;
  final reviewsNow = reviewsIn(current.first, end);
  final reviewsBefore = reviewsIn(previous.first, current.first);

  Map<StatTile, int> tiles(Map<String, int> m, int reviews) => {
        StatTile.profileViews: m[StatField.profileViews]!,
        StatTile.eventViews: m[StatField.eventViews]!,
        StatTile.promoViews: m[StatField.promoViews]!,
        StatTile.directions: m[StatField.directions]!,
        StatTile.reviews: reviews,
        StatTile.interactions: StatField.all.fold(0, (sum, f) => sum + m[f]!) + reviews,
      };

  final now = tiles(sums(current), reviewsNow);
  final before = tiles(sums(previous), reviewsBefore);
  final activityNow = current.fold(0, (sum, s) => sum + activity(s));
  final activityBefore = previous.fold(0, (sum, s) => sum + activity(s));

  return StatsView(
    buckets: [for (final s in current) StatsBucket(start: s, value: activity(s), current: s == current.last)],
    totals: now,
    deltas: {for (final t in StatTile.values) t: _delta(now[t]!, before[t]!)},
    activityTotal: activityNow,
    activityDelta: _delta(activityNow, activityBefore),
  );
}

/// « 1 248 » : séparateur de milliers espace fine insécable (U+202F), usage typographique français.
/// Helper local plutôt que `intl` : le paquet n'est qu'une dépendance transitive du pro.
String formatCount(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(' ');
    out.write(digits[i]);
  }
  return out.toString();
}

/// « +12% », « -4% » : le signe est toujours affiché (p-109).
String formatDelta(int delta) => delta >= 0 ? '+$delta%' : '$delta%';
