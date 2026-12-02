/// Zones où WineShare Pro est ouvert. Pour l'instant : l'Île-de-France seule. Pour ouvrir une région, ajouter ses
/// départements dans [kOpenDepartments] ET dans `openDepartment()` de `server/firestore.rules` (les règles refusent
/// un dossier hors zone).
const String kOpenRegionName = 'Île-de-France';

/// Codes des départements ouverts (Paris, Seine-et-Marne, Yvelines, Essonne, Hauts-de-Seine, Seine-Saint-Denis,
/// Val-de-Marne, Val-d'Oise).
const Set<String> kOpenDepartments = {'75', '77', '78', '91', '92', '93', '94', '95'};

/// Code postal français à 5 chiffres, espaces autour tolérés ; `null` s'il n'est pas valide.
String? normalizePostalCode(String raw) {
  final v = raw.trim();
  return RegExp(r'^\d{5}$').hasMatch(v) ? v : null;
}

/// Code du département d'un code postal valide (« 2A »/« 2B » n'existent pas en code postal : la Corse est 20xxx).
/// Outre-mer : trois premiers chiffres (971…), qui ne sont jamais dans la zone ouverte.
String? departmentOfPostalCode(String raw) {
  final cp = normalizePostalCode(raw);
  if (cp == null) return null;
  return cp.startsWith('97') || cp.startsWith('98') ? cp.substring(0, 3) : cp.substring(0, 2);
}

/// Le code postal est dans une zone ouverte. Code invalide = `false`.
bool isOpenPostalCode(String raw) {
  final d = departmentOfPostalCode(raw);
  return d != null && kOpenDepartments.contains(d);
}
