# WsGlyphs : les icônes de la maquette, en police

`lib/ui/theme/ws_glyphs.dart` (classe `WsGlyphs`) et `assets/fonts/WsIcons.ttf` sont générés. La classe ne s'appelle pas `WsIcons` : ce nom est déjà celui des chemins des neuf icônes SVG en couleurs du ticket 57 (`lib/ui/widgets/ws_svg_icon.dart`). Ils viennent du jeu de variantes « Icons » de la maquette Figma (fichier `iJu0HOwRS0RCxUdqrrFnTR`, page « Design System », nœud `949:12027`).

- `svg/` : les 96 icônes monochromes du jeu, 24 × 24, en tracés pleins (les contours ont été convertis en formes dans Figma). Les six logos de marque du jeu (Apple, Google, Facebook, Instagram, Meta, X) n'y sont pas : une police n'a qu'une couleur.
- `profile-filled.svg` (variante `Nom=profile-filled`, nœud `955:7699`, ajoutée le 19/11 pour l'onglet Profil) : Figma l'exporte en deux formes remplies ET cernées d'un trait de 1,5. Faute de pouvoir convertir le trait dans Figma, chaque forme a été élargie de 0,75 par calcul (formes convexes, décalage le long de la normale), ce qui donne le même dessin.
- Une icône à deux tons dans la maquette devient pleine : une police ne porte pas d'opacité.

## Régénérer

Depuis la racine du paquet, après avoir remplacé ou ajouté des fichiers dans `svg/` (nom en minuscules avec tirets, zone de 24 × 24, formes pleines seulement, sans contour ni cadre de rognage) :

```bash
npx svgo@4 -f tool/ws_icons/svg -o /tmp/ws-icons-net
npx fantasticon@4 /tmp/ws-icons-net -o /tmp/ws-icons-out --name WsIcons --font-types ttf --asset-types json --normalize --font-height 1024
node tool/ws_icons/generate.cjs /tmp/ws-icons-out
fvm flutter test test/theme/ws_glyphs_test.dart
```

Les codes des glyphes sont réattribués à chaque génération : la police et la classe Dart se commitent ensemble.

## Vérifier le rendu

Dessiner tous les glyphes sur une image et les regarder : une forme mal exportée (cadre de rognage pris pour une forme, morceau décalé) donne un carré plein ou une icône déformée, que les tests ne voient pas.
