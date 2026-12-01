/// Prix d'un vin dans un établissement (même règle que `_price` / `_priceUnit` de la fiche).
library;

/// « 12 € », « 9,50 € » — virgule décimale, sans décimale inutile.
String formatEuros(double v) => '${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2).replaceAll('.', ',')} €';

/// Prix affiché : le verre d'abord, sinon la bouteille ; `null` si l'établissement n'a saisi aucun prix.
({double amount, bool glass})? displayPrice({double? glass, double? bottle}) => glass != null
    ? (amount: glass, glass: true)
    : bottle != null
        ? (amount: bottle, glass: false)
        : null;
