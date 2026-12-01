/// Affichages et validation de l'onglet « Avis clients » (spec messagerie §3.4). Dart pur.
library;

/// Longueur maximale d'une réponse à un avis.
const int kReplyMaxLength = 500;

/// « 4,2 » : une décimale, virgule française (même rendu que la fiche client).
String formatRating(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// Clé d'erreur de la réponse, ou null si elle est publiable. La longueur est bornée par le champ.
String? validateReply(String text) => text.trim().isEmpty ? 'app.reviews.reply-sheet.error-empty' : null;

/// 1er du mois de [now] à minuit, heure du téléphone.
/// Même fuseau que `opening_hours.dart` (Europe/Paris).
DateTime startOfMonth(DateTime now) => DateTime(now.year, now.month);
