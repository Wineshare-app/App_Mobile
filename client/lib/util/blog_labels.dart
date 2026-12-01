import 'package:core_kosmos/core_kosmos.dart';

/// Libellés du blog. Mois via les clés `date.month-index` : `intl` n'a aucune locale initialisée
/// (cf. `EventDates`, propre à la section Évènements).
abstract class BlogLabels {
  /// « 12 juin », ou « 3 mars 2025 » hors de l'année courante.
  static String date(DateTime d, {DateTime? now}) {
    final label = '${d.day} ${'date.month-index.${d.month}'.tr()}';
    return d.year == (now ?? DateTime.now()).year ? label : '$label ${d.year}';
  }

  /// « 5 min de lecture »
  static String readingTime(int minutes) => 'app.blog.reading-time'.tr(namedArgs: {'minutes': '$minutes'});
}
