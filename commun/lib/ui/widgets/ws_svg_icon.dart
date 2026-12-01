import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Icônes exportées du Figma (ticket 57), embarquées telles quelles dans `assets/icons/`.
/// Les couleurs sont celles du fichier : ne pas les teinter.
abstract final class WsIcons {
  static const String heart = 'assets/icons/fil-coeur-contour.svg'; // non aimé
  static const String heartFilled = 'assets/icons/fil-coeur.svg'; // aimé : plein, bleu nuit
  static const String comment = 'assets/icons/fil-commentaire.svg';
  static const String share = 'assets/icons/fil-partage.svg';
  static const String go = 'assets/icons/fil-sy-rendre.svg';
  static const String more = 'assets/icons/fil-ooo.svg'; // « ⋯ » gris de la carte du fil
  static const String heroBack = 'assets/icons/fiche-retour.svg'; // 12 x 21
  static const String heroShare = 'assets/icons/fiche-partage.svg'; // 20 x 20
  static const String heroMore = 'assets/icons/fiche-plus.svg'; // « ⋯ » navy des en-têtes de fiche
  static const List<String> all = [heart, heartFilled, comment, share, go, more, heroBack, heroShare, heroMore];
}

/// Affiche une icône de [WsIcons] ; [width] / [height] en points de maquette (carré par défaut).
/// La clé est le chemin du fichier : c'est ce que les tests cherchent.
class WsSvgIcon extends StatelessWidget {
  final String asset;
  final double width;
  final double? height;
  const WsSvgIcon(this.asset, {super.key, this.width = 24, this.height});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        asset,
        package: 'commun',
        key: ValueKey(asset),
        width: formatWidth(width),
        height: formatWidth(height ?? width),
      );
}
