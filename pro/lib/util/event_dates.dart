// Même logique que WineShare-client/lib/util/event_dates.dart.
import 'package:core_kosmos/core_kosmos.dart';

/// Libellés de date de la section Évènements, construits depuis les clés fr-FR
/// (`date.weekday`, `date.weekday-short`, `date.month-index`) : `intl` est présent mais aucune
/// locale n'est initialisée (`initializeDateFormatting` n'est appelé nulle part), donc
/// `DateFormat('EEEE', 'fr_FR')` lèverait. Les clés sont la convention du projet de toute façon.
abstract class EventDates {
  static String _weekday(DateTime d) => 'date.weekday.${d.weekday}'.tr();
  static String _weekdayShort(DateTime d) => 'date.weekday-short.${d.weekday}'.tr();
  static String _month(DateTime d) => 'date.month-index.${d.month}'.tr();
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// « 19h00 »
  static String time(DateTime d) => '${d.hour}h${d.minute.toString().padLeft(2, '0')}';

  /// Pastille de la carte : « 14 » et « JUIN ».
  /// Au-delà de 4 lettres le mois est abrégé (« NOV. ») : sinon le `FittedBox` de la pastille rétrécit aussi le jour.
  static (String day, String month) badge(DateTime d) {
    final month = _month(d);
    return ('${d.day}', (month.length > 4 ? 'date.month-short.${d.month}'.tr() : month).toUpperCase());
  }

  /// Bande de dates : « 14 » et « LUN ».
  static (String day, String weekday) strip(DateTime d) => ('${d.day}', _weekdayShort(d).toUpperCase());

  /// Ligne des réservations : « Sam. 14 juin · 19h00 ».
  static String short(DateTime d) => '${_weekdayShort(d)}. ${d.day} ${_month(d)} · ${time(d)}';

  /// Ligne de la fiche : « Samedi 14 juin · 19h00 – 22h00 » (ou sans fin si elle manque).
  static String full(DateTime start, DateTime? end) {
    final base = '${_weekday(start)} ${start.day} ${_month(start)} · ${time(start)}';
    return end == null ? base : '$base – ${time(end)}';
  }

  /// Format unique des champs de date du pro : « 14/06 19h00 », l'année seulement quand elle
  /// diffère de l'année courante (« 14/06/2027 19h00 »). La maquette écrit « 19h00 » en liste et
  /// « 19h » au formulaire : un seul format des deux côtés.
  static String compact(DateTime d, {DateTime? now}) {
    final year = d.year == (now ?? DateTime.now()).year ? '' : '/${d.year}';
    return '${_two(d.day)}/${_two(d.month)}$year ${time(d)}';
  }
}
