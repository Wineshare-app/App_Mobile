// Recopie la police WsIcons et écrit lib/ui/theme/ws_glyphs.dart (classe WsGlyphs) à partir de la table de codes de fantasticon.
// Usage (depuis la racine du paquet) : node tool/ws_icons/generate.cjs <dossier de sortie de fantasticon>
// Voir tool/ws_icons/README.md pour la chaîne complète.
const fs = require("fs");
const path = require("path");

const out = path.resolve(process.argv[2] ?? "");
const codes = JSON.parse(fs.readFileSync(path.join(out, "WsIcons.json"), "utf8"));
const names = Object.keys(codes).sort();
const svgs = fs.readdirSync(path.join(__dirname, "svg")).filter((f) => f.endsWith(".svg")).map((f) => f.slice(0, -4)).sort();
if (JSON.stringify(names) !== JSON.stringify(svgs)) throw new Error("la police et tool/ws_icons/svg ne portent pas les mêmes icônes");

const camel = (n) => n.split("-").map((p, i) => (i === 0 ? p : p[0].toUpperCase() + p.slice(1))).join("");
const idents = names.map(camel);
if (new Set(idents).size !== idents.length) throw new Error("deux icônes donnent le même identifiant Dart");

const dart = `// GÉNÉRÉ par tool/ws_icons/generate.cjs : ne pas modifier à la main (voir tool/ws_icons/README.md).
import 'package:flutter/widgets.dart';

/// Icônes de la maquette (jeu Figma « Icons », page Design System), rendues par la police \`WsIcons\`.
/// Une icône absente d'ici reste en \`Iconsax\` : la maquette ne la dessine pas.
/// À ne pas confondre avec \`WsIcons\` (ws_svg_icon.dart) : les chemins des neuf icônes SVG en couleurs du ticket 57.
abstract final class WsGlyphs {
  static const String _family = 'WsIcons';
  static const String _package = 'commun';

${names.map((n, i) => `  static const IconData ${idents[i]} = IconData(0x${codes[n].toString(16)}, fontFamily: _family, fontPackage: _package);`).join("\n")}

  /// Toutes les icônes, par nom dans la maquette.
  static const Map<String, IconData> values = {
${names.map((n, i) => `    '${n}': ${idents[i]},`).join("\n")}
  };
}
`;
fs.mkdirSync(path.resolve("assets/fonts"), { recursive: true });
fs.copyFileSync(path.join(out, "WsIcons.ttf"), path.resolve("assets/fonts/WsIcons.ttf"));
fs.writeFileSync(path.resolve("lib/ui/theme/ws_glyphs.dart"), dart);
console.log(`${names.length} icônes : assets/fonts/WsIcons.ttf et lib/ui/theme/ws_glyphs.dart écrits`);
