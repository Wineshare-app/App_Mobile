/// Vrai si l'utilisateur a 18 ans révolus à [now] (défaut : aujourd'hui).
bool isAtLeast18(DateTime birthdate, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final eighteenth = DateTime(birthdate.year + 18, birthdate.month, birthdate.day);
  return !eighteenth.isAfter(DateTime(today.year, today.month, today.day));
}
