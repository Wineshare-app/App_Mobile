import 'dart:convert';

import '../controller/wine_draft.dart';
import 'wine_display.dart';

const kWineCsvMaxBytes = 1024 * 1024; // 1 Mo
const kWineCsvMaxRows = 500;
const kWineCsvMaxText = 200; // caractères, par intitulé / région / appellation
const kWineCsvHeaders = ['Intitulé', 'Prix au verre', 'Prix bouteille', 'Région', 'Pays', 'Appellation'];

enum WineCsvFailure { empty, tooLarge, missingColumns, tooManyRows, noRows }

enum WineCsvIssue { columns, length, name, region, prices, price }

/// Résultat de la lecture d'un CSV de carte : les lignes valides, les lignes en défaut, ou un refus du fichier entier.
class WineCsvResult {
  /// Lignes valides, dans l'ordre du fichier.
  final List<WineDraft> wines;

  /// (numéro de ligne dans le fichier, motif) ; l'en-tête est la ligne 1.
  final List<(int, WineCsvIssue)> issues;
  final WineCsvFailure? failure;

  /// Libellés de [kWineCsvHeaders] absents, si [failure] vaut `missingColumns`.
  final List<String> missingColumns;

  const WineCsvResult({this.wines = const [], this.issues = const [], this.failure, this.missingColumns = const []});

  /// Tout ou rien : une seule ligne en défaut bloque l'import.
  bool get canImport => failure == null && issues.isEmpty && wines.isNotEmpty;
}

/// `null` = fichier trop gros pour être lu.
WineCsvResult parseWineCsv(List<int>? bytes) {
  if (bytes == null || bytes.length > kWineCsvMaxBytes) return const WineCsvResult(failure: WineCsvFailure.tooLarge);
  final text = _decode(bytes);
  if (text.trim().isEmpty) return const WineCsvResult(failure: WineCsvFailure.empty);

  final records = _records(text, _separator(text))..removeWhere((r) => r.fields.every((f) => f.isEmpty));
  if (records.isEmpty) return const WineCsvResult(failure: WineCsvFailure.empty);

  final cols = <String, int>{};
  for (var i = 0; i < records.first.fields.length; i++) {
    cols.putIfAbsent(_norm(records.first.fields[i]), () => i);
  }
  final idx = [for (final h in kWineCsvHeaders) cols[_norm(h)]];
  // idx : 0 intitulé, 1 verre, 2 bouteille, 3 région, 4 pays, 5 appellation.
  final missing = [
    if (idx[0] == null) kWineCsvHeaders[0],
    if (idx[1] == null && idx[2] == null) ...[kWineCsvHeaders[1], kWineCsvHeaders[2]],
    if (idx[3] == null) kWineCsvHeaders[3],
  ];
  if (missing.isNotEmpty) return WineCsvResult(failure: WineCsvFailure.missingColumns, missingColumns: missing);

  final rows = records.sublist(1);
  if (rows.length > kWineCsvMaxRows) return const WineCsvResult(failure: WineCsvFailure.tooManyRows);
  if (rows.isEmpty) return const WineCsvResult(failure: WineCsvFailure.noRows);

  final wines = <WineDraft>[];
  final issues = <(int, WineCsvIssue)>[];
  final width = records.first.fields.length;
  for (final r in rows) {
    // Un champ non vide au-delà de l'en-tête : colonnes décalées (ex. « 6,50 » sans guillemets), le vin serait faux.
    if (r.fields.skip(width).any((f) => f.isNotEmpty)) {
      issues.add((r.line, WineCsvIssue.columns));
      continue;
    }
    String cell(int? i) => i == null || i >= r.fields.length ? '' : r.fields[i];
    final (country, region) = _country(cell(idx[4]), cell(idx[3]));
    if ([cell(idx[0]), region, cell(idx[5])].any((t) => t.length > kWineCsvMaxText)) {
      issues.add((r.line, WineCsvIssue.length));
      continue;
    }
    final draft = WineDraft(
      name: cell(idx[0]),
      glassPrice: _price(cell(idx[1])),
      bottlePrice: _price(cell(idx[2])),
      region: region,
      country: country,
      appellation: cell(idx[5]),
    );
    if (draft.canSubmit) {
      wines.add(draft);
    } else {
      issues.add((r.line, _issue(draft)));
    }
  }
  return WineCsvResult(wines: wines, issues: issues);
}

// Même validation que le formulaire (WineDraft) : on ne fait que nommer le premier motif.
WineCsvIssue _issue(WineDraft d) => d.name.trim().isEmpty
    ? WineCsvIssue.name
    : d.region.trim().isEmpty
        ? WineCsvIssue.region
        : d.glassPrice.isEmpty && d.bottlePrice.isEmpty
            ? WineCsvIssue.prices
            : WineCsvIssue.price;

// Windows-1252 = latin1, sauf 0x80-0x9F (€, œ, ’…) : c'est l'encodage des CSV d'Excel sous Windows.
const _cp1252 = '€\u0081‚ƒ„…†‡ˆ‰Š‹Œ\u008DŽ\u008F\u0090‘’“”•–—˜™š›œ\u009DžŸ';

String _decode(List<int> bytes) {
  final body = bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF ? bytes.sublist(3) : bytes;
  try {
    return utf8.decode(body);
  } on FormatException {
    return String.fromCharCodes(body.map((b) => b >= 0x80 && b <= 0x9F ? _cp1252.codeUnitAt(b - 0x80) : b)); // fichiers enregistrés par Excel
  }
}

/// Le séparateur qui donne le plus de champs sur la première ligne non vide ; `;` à égalité.
String _separator(String text) {
  var best = ';', bestCount = 0;
  for (final s in [';', ',', '\t']) {
    final n = _records(text, s, firstOnly: true).where((r) => r.fields.any((f) => f.isNotEmpty)).firstOrNull?.fields.length ?? 0;
    if (n > bestCount) (best, bestCount) = (s, n);
  }
  return best;
}

typedef _Record = ({int line, List<String> fields});

/// Analyse RFC 4180. `line` = ligne physique où commence l'enregistrement (1 = première ligne).
/// [firstOnly] : s'arrête après le premier enregistrement non vide (détection du séparateur).
List<_Record> _records(String text, String sep, {bool firstOnly = false}) {
  final out = <_Record>[];
  var fields = <String>[], buf = StringBuffer();
  var quoted = false, stop = false, line = 1, startLine = 1;

  void flush() {
    fields.add(buf.toString().trim());
    buf = StringBuffer();
    out.add((line: startLine, fields: fields));
    stop = firstOnly && fields.any((f) => f.isNotEmpty);
    fields = [];
  }

  for (var i = 0; i < text.length && !stop; i++) {
    final c = text[i];
    final crlf = c == '\r' && i + 1 < text.length && text[i + 1] == '\n';
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        if (c == '\n' || (c == '\r' && !crlf)) line++;
        buf.write(c);
      }
    } else if (c == '"' && buf.toString().trim().isEmpty) {
      // Un guillemet n'ouvre un champ qu'en début de champ ; ailleurs (« 3" »), c'est un caractère ordinaire.
      buf.clear();
      quoted = true;
    } else if (c == sep) {
      fields.add(buf.toString().trim());
      buf = StringBuffer();
    } else if (c == '\n' || c == '\r') {
      flush();
      if (crlf) i++;
      startLine = ++line;
    } else {
      buf.write(c);
    }
  }
  if (!stop && (buf.isNotEmpty || fields.isNotEmpty)) flush();
  return out;
}

String _price(String s) => s.replaceAll(RegExp(r'[\s   €]'), '');

/// Code ISO (ou nom) → (code, région). Pays vide = défaut du formulaire ; pays inconnu : code vide, et le pays
/// saisi rejoint la région pour ne pas perdre l'information.
(String, String) _country(String pays, String region) {
  if (pays.isEmpty) return ('FR', region);
  final n = _norm(pays);
  for (final (code, name) in kWineCountries) {
    if ((code.isNotEmpty && _norm(code) == n) || _norm(name) == n) return (code, region);
  }
  return ('', region.isEmpty ? region : '$region, $pays');
}

const _accents = {
  'àâäá': 'a', 'ç': 'c', 'éèêë': 'e', 'îïí': 'i', 'ôöó': 'o', 'ùûüú': 'u', 'ÿ': 'y', 'ñ': 'n', 'œ': 'oe', 'æ': 'ae',
};

/// Minuscules, sans accents, sans caractère non alphanumérique.
String _norm(String s) {
  var out = s.toLowerCase();
  _accents.forEach((from, to) {
    for (final c in from.split('')) {
      out = out.replaceAll(c, to);
    }
  });
  return out.replaceAll(RegExp(r'[^a-z0-9]'), '');
}
