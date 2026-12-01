/// Libellés du fil de notifications : commun ne traduit rien, chaque app passe les siens (déjà traduits).
class WsNotificationsLabels {
  final String title, emptyTitle, emptyMessage, errorTitle, errorMessage, retry;

  /// Ancienneté courte (p-010) : « À l'instant », puis « 25min », « 1h », « 2j ».
  final String ageNow;
  final String Function(int minutes) ageMinutes;
  final String Function(int hours) ageHours;
  final String Function(int days) ageDays;

  /// Extrait du commentaire tel qu'affiché dans la bulle (guillemets compris).
  final String Function(String excerpt) excerpt;

  const WsNotificationsLabels({
    required this.title,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.errorTitle,
    required this.errorMessage,
    required this.retry,
    required this.ageNow,
    required this.ageMinutes,
    required this.ageHours,
    required this.ageDays,
    required this.excerpt,
  });

  /// [at] `null` (horodatage serveur en attente) ou dans le futur (horloge du téléphone en retard) = [ageNow].
  /// Au-delà d'une semaine, la date `jj/mm/aaaa`.
  String age(DateTime? at, {DateTime? now}) {
    final diff = at == null ? Duration.zero : (now ?? DateTime.now()).difference(at);
    if (diff.inMinutes < 1) return ageNow;
    if (diff.inHours < 1) return ageMinutes(diff.inMinutes);
    if (diff.inDays < 1) return ageHours(diff.inHours);
    if (diff.inDays < 7) return ageDays(diff.inDays);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(at!.day)}/${two(at.month)}/${at.year}';
  }
}
