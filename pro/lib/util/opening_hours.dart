/// Horaires d'ouverture d'un établissement (p-094) — modèle et calcul.
///
/// **Représentation : minutes murales depuis minuit, `close` autorisé à dépasser 1440.**
///
/// ```
/// mon: {closed: false, open: 1080, close: 1440}   // 18:00 – 00:00
/// thu: {closed: false, open: 1080, close: 1560}   // 18:00 – 02:00
/// sat: {closed: false, open:  960, close: 1560}   // 16:00 – 02:00
/// sun: {closed: true}
/// ```
///
/// Ni `DateTime` ni `Timestamp` : ils fixent un instant sur un fuseau, donc un « 18:00 » saisi
/// en août se relirait 17:00 en janvier. Ni une chaîne « 18:00 » : ni comparable, ni indexable.
///
/// Dart pur, aucun `DateFormat`, `now` injectable : les tests ne dépendent pas de l'heure
/// d'exécution ni d'un widget.
///
/// Calcul dans le fuseau de l'appareil, celui des établissements (Europe/Paris).
library;

/// Clés de `openingHours`, indexées par `DateTime.weekday - 1`.
const List<String> kOpeningHoursDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

/// Plage d'un jour, normalisée : `close` toujours > `open`, et peut dépasser 1440.
typedef DayRange = ({int open, int close});

abstract class OpeningHours {
  /// Une fermeture avant l'ouverture se lit comme « le lendemain » ; au-delà de 06:00 (360 min), c'est une faute de saisie.
  static const lastNextDayClose = 360;

  /// Plage saisie acceptable : fermeture après l'ouverture, ou le lendemain au plus tard à [lastNextDayClose] (hors mêmes heures).
  static bool closeAllowed({required int open, required int close}) =>
      close > open || (close < open && close <= lastNextDayClose);

  /// Lecture **tolérante** d'un jour. `null` = fermé, absent, ou valeur inattendue.
  ///
  /// Rien de ce qui vient de Firestore ne doit pouvoir lever : `openingHours` est une `Map`
  /// brute non typée et les documents existants ne la portent pas du tout. C'est le piège déjà
  /// payé sur `images[]`, où un cast qui lève fait disparaître l'établissement de `fetchAll`.
  static DayRange? rangeOf(dynamic day) {
    if (day is! Map) return null;
    if (day['closed'] == true) return null;
    final o = day['open'], c = day['close'];
    if (o is! num || c is! num) return null;
    final open = o.toInt();
    if (open < 0 || open >= 1440) return null;
    var close = c.toInt();
    // Minuit vaut 1440, jamais 0 : sans ça une plage qui déborde sur le lendemain
    // (jeudi 18:00–02:00) n'est plus comparable.
    if (close <= open) close += 1440;
    return (open: open, close: close);
  }

  /// Forme canonique écrite en base : les 7 jours, `close` toujours > `open`. Idempotente.
  static Map<String, dynamic> normalize(Map<String, dynamic>? hours) {
    final out = <String, dynamic>{};
    for (final key in kOpeningHoursDays) {
      final r = rangeOf(hours?[key]);
      out[key] = r == null ? {'closed': true} : {'closed': false, 'open': r.open, 'close': r.close};
    }
    return out;
  }

  /// `true` si l'établissement est ouvert à [now] (défaut : maintenant).
  static bool isOpenAt(Map<String, dynamic>? hours, {DateTime? now}) => _openRange(hours, now ?? DateTime.now()) != null;

  /// Heure de fermeture en cours (« 22h », « 22h30 », « 2h »), ou `null` si c'est fermé.
  /// Le libellé complet « Ouvert jusqu'à … » est côté UI.
  static String? openUntilLabel(Map<String, dynamic>? hours, {DateTime? now}) {
    final r = _openRange(hours, now ?? DateTime.now());
    return r == null ? null : _hLabel(r.close);
  }

  /// Ligne de p-094 : « 18:00 – 00:00 », ou [closedLabel] si le jour est fermé.
  /// Le libellé est passé en paramètre — ce fichier a vocation à remonter dans `commun`, où
  /// aucun `.tr()` n'est autorisé.
  static String formatRange(dynamic day, {required String closedLabel}) {
    final r = rangeOf(day);
    return r == null ? closedLabel : '${_hhmm(r.open)} – ${_hhmm(r.close)}';
  }

  /// La plage en cours, ou `null`. Regarde le jour même **puis la veille** : samedi 16:00–02:00
  /// laisse l'établissement ouvert un dimanche marqué « Fermé ». Intervalle `[open, close)`.
  static DayRange? _openRange(Map<String, dynamic>? hours, DateTime now) {
    final minutes = now.hour * 60 + now.minute;
    for (var back = 0; back <= 1; back++) {
      final r = rangeOf(hours?[_key(now.weekday - back)]);
      final m = minutes + back * 1440;
      if (r != null && m >= r.open && m < r.close) return r;
    }
    return null;
  }

  /// `DateTime.weekday - 1`, bouclé : lundi moins un jour = dimanche.
  static String _key(int weekday) => kOpeningHoursDays[(weekday - 1) % 7];

  /// 1440 (minuit) ressort « 00:00 », 1560 « 02:00 » — conforme à p-094.
  static String _hhmm(int minutes) {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  /// « 22h » quand les minutes sont à 0, « 22h30 » sinon, « 2h » après minuit.
  static String _hLabel(int minutes) {
    final m = minutes % 1440;
    final h = m ~/ 60, min = m % 60;
    return min == 0 ? '${h}h' : '${h}h${min.toString().padLeft(2, '0')}';
  }
}
