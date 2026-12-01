import 'dart:math';

/// Haversine, en mètres : la précision qu'il faut pour « à proximité ».
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
  final a = sin(dLat / 2) * sin(dLat / 2) + cos(rad(lat1)) * cos(rad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
  return 2 * r * atan2(sqrt(a), sqrt(1 - a));
}

/// « 40 m », « 1,2 km », « 12 km » (fr).
String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  final km = meters / 1000;
  return km < 10 ? '${km.toStringAsFixed(1).replaceAll('.', ',')} km' : '${km.round()} km';
}

const _accents = 'àáâäãåçèéêëìíîïñòóôöõùúûüýÿ';
const _plain = 'aaaaaaceeeeiiiinooooouuuuyy';

/// Minuscules sans accents, pour les recherches par préfixe.
String normalize(String s) {
  final b = StringBuffer();
  for (final c in s.toLowerCase().runes) {
    final ch = String.fromCharCode(c);
    final i = _accents.indexOf(ch);
    b.write(i == -1 ? ch : _plain[i]);
  }
  return b.toString();
}
