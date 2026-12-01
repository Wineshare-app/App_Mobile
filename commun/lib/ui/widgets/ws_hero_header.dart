import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import 'ws_svg_icon.dart';

/// Bouton rond posé sur une image d'en-tête (Figma : 40 x 40, blanc 92 %, ombre 0/2 flou 8, sans bordure).
/// Translucide mais assez opaque pour rester lisible sur une image claire ou sombre.
/// Icône : [icon] (Iconsax, pour les boutons absents du Figma) ou [svg] (export Figma embarqué).
class WsHeroButton extends StatelessWidget {
  final IconData? icon;
  final Widget? svg;
  final VoidCallback onTap;
  const WsHeroButton({super.key, this.icon, this.svg, required this.onTap}) : assert((icon == null) != (svg == null));
  const WsHeroButton.back({super.key, required this.onTap}) : icon = null, svg = const WsSvgIcon(WsIcons.heroBack, width: 12, height: 21);
  const WsHeroButton.share({super.key, required this.onTap}) : icon = null, svg = const WsSvgIcon(WsIcons.heroShare, width: 20);
  const WsHeroButton.more({super.key, required this.onTap}) : icon = null, svg = const WsSvgIcon(WsIcons.heroMore);

  @override
  Widget build(BuildContext context) => Container(
        width: formatWidth(WsDimens.estHeroButton),
        height: formatWidth(WsDimens.estHeroButton),
        decoration: const BoxDecoration(
          color: WsColor.heroButtonFill,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: WsColor.heroButtonShadow, offset: Offset(0, 2), blurRadius: 8)],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Center(child: svg ?? Icon(icon, size: formatWidth(20), color: WsColor.navy)),
          ),
        ),
      );
}

/// En-tête image repliable, partagé par la fiche établissement (U4.5) et la fiche événement.
/// À plier, l'image laisse place à [condensed] ; les [actions] disparaissent alors, et sont
/// retirées de la mise en page une fois invisibles pour libérer la largeur du sous-titre.
///
/// La bascule se fait sur le DERNIER QUART du repli, franchement : en fondu linéaire, le bloc
/// condensé s'affiche à mi-course par-dessus la photo et devient illisible (constaté sur appareil).
class WsHeroHeader extends StatelessWidget {
  final String? imageUrl;
  /// Pastille posée en bas à gauche de l'image (« Partenaire », « Événement partenaire »).
  final Widget? badge;
  /// Boutons ronds à droite du retour ; masqués une fois replié.
  final List<Widget> actions;
  /// Bloc qui apparaît dans la barre repliée. `null` = pas de barre condensée.
  final Widget? condensed;
  final VoidCallback onBack;
  final double expandedHeight;

  const WsHeroHeader({
    super.key,
    this.imageUrl,
    this.badge,
    this.actions = const [],
    this.condensed,
    required this.onBack,
    this.expandedHeight = WsDimens.heroHeight,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final expanded = formatHeight(expandedHeight);
    final toolbar = formatHeight(WsDimens.estAppBar);
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      automaticallyImplyLeading: false,
      backgroundColor: WsColor.feedBackground,
      expandedHeight: expanded,
      toolbarHeight: toolbar,
      flexibleSpace: LayoutBuilder(builder: (context, c) {
        final maxH = expanded + top, minH = toolbar + top;
        final raw = maxH == minH ? 1.0 : (1 - ((c.maxHeight - minH) / (maxH - minH))).clamp(0.0, 1.0);
        final t = ((raw - .75) / .25).clamp(0.0, 1.0);
        return Stack(fit: StackFit.expand, children: [
          if (imageUrl != null)
            Opacity(
              opacity: 1 - t,
              child: CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
            ),
          if (badge != null)
            Positioned(
              left: formatWidth(WsDimens.estPartnerBadgeInset),
              bottom: formatHeight(15),
              child: Opacity(opacity: 1 - t, child: badge!),
            ),
          Positioned(
            left: formatWidth(WsDimens.estHeroButtonInset),
            right: formatWidth(WsDimens.estHeroButtonInset),
            top: top + formatHeight(WsDimens.estHeroButtonInset),
            child: Row(children: [
              WsHeroButton.back(onTap: onBack),
              Expanded(
                child: condensed == null
                    ? const SizedBox.shrink()
                    : IgnorePointer(
                        ignoring: t < .5,
                        child: Opacity(
                          opacity: t,
                          child: Padding(padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estBlockGap)), child: condensed!),
                        ),
                      ),
              ),
              if (actions.isNotEmpty && t < .99)
                IgnorePointer(
                  ignoring: t > .5,
                  child: Opacity(
                    opacity: 1 - t,
                    child: Row(children: [
                      for (final (i, a) in actions.indexed) ...[
                        if (i > 0) sw(WsDimens.estHeroButtonGap),
                        a,
                      ],
                    ]),
                  ),
                ),
            ]),
          ),
        ]);
      }),
    );
  }
}
