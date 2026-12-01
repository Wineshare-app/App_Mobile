import '../model/wine_entry.dart';
import 'quota.dart';

/// Pays proposés par la feuille « Région & Appellation » (code ISO, nom affiché). « » = Autre : ni drapeau,
/// ni suffixe de pays dans `region`.
const List<(String, String)> kWineCountries = [
  ('FR', 'France'), ('IT', 'Italie'), ('ES', 'Espagne'), ('PT', 'Portugal'), ('DE', 'Allemagne'),
  ('AT', 'Autriche'), ('CH', 'Suisse'), ('US', 'États-Unis'), ('AR', 'Argentine'), ('CL', 'Chili'),
  ('ZA', 'Afrique du Sud'), ('AU', 'Australie'), ('NZ', 'Nouvelle-Zélande'), ('', 'Autre'),
];

String countryName(String code) =>
    kWineCountries.firstWhere((c) => c.$1 == code.toUpperCase(), orElse: () => ('', '')).$2;

/// « 🇫🇷 » depuis « FR » (indicateurs régionaux Unicode) ; « » si le code n'a pas 2 lettres.
String flagOf(String code) {
  final c = code.toUpperCase();
  if (!RegExp(r'^[A-Z]{2}$').hasMatch(c)) return '';
  return String.fromCharCodes(c.codeUnits.map((u) => 0x1F1E6 + u - 0x41));
}

/// « Bordeaux » + FR → « Bordeaux, France », forme stockée (compatible avec le seed et `WsWineRow`).
String composeRegion(String region, String code) {
  final r = region.trim();
  final name = code.isEmpty ? '' : countryName(code);
  return r.isEmpty || name.isEmpty || name == 'Autre' ? r : '$r, $name';
}

/// Inverse de [composeRegion] pour remplir le champ Région en modification.
String splitRegion(String stored, String code) {
  final name = code.isEmpty ? '' : countryName(code);
  final suffix = ', $name';
  return name.isNotEmpty && stored.endsWith(suffix) ? stored.substring(0, stored.length - suffix.length) : stored;
}

/// « 🇫🇷 Bordeaux, France • Margaux AOC » (carte pro, maquette).
String originLine(WineEntry e) => [
      '${flagOf(e.country)} ${e.region}'.trim(),
      e.appellation,
    ].where((s) => s.isNotEmpty).join(' • ');

/// « 12 € », « 9,50 € ».
String formatPrice(double v) =>
    '${v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(2).replaceAll('.', ',')} €';

/// Déplacement d'un élément selon la convention d'`onReorder` de `ReorderableListView` : quand l'élément
/// descend, `newIndex` compte encore sa place d'origine, d'où le `- 1`.
List<T> moveItem<T>(List<T> list, int oldIndex, int newIndex) {
  final out = [...list];
  final item = out.removeAt(oldIndex);
  out.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
  return out;
}

/// Vin masqué côté client (au-delà de la limite gratuite) : grisé dans la liste pro. Un compte Premium n'a
/// aucune limite.
bool isHiddenAt(int index, {bool premium = false}) => !premium && index >= kFreeWineDisplay;
