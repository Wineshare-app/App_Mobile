import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';

/// Contrôles de la fiche établissement (p-093) que ni `commun` ni `ui_kosmos_v4` ne fournissent.
/// Écrits ici et non dans commun : une seconde session y travaille, et ces deux formes ne
/// servent qu'à l'app pro.
///
/// Les champs texte, eux, ne sont PAS ici : `FormClassicField` de `ui_kosmos_v4`, thémé par
/// `UiThemeKeys.formField` (fond blanc, coins arrondis, placeholder gris), rend déjà l'aspect
/// de p-093 — la coquille maison qui le simulait a été supprimée.

/// Segmenté « Bar à vin | Caviste » : piste grise en pilule, segment actif vert plein.
class EstSegmented extends StatelessWidget {
  final List<String> labels;
  final int activeIndex;
  final ValueChanged<int>? onChanged;

  /// Réglages de p-109 (piste plus basse, pastille pleine hauteur) ; par défaut, ceux de p-093.
  final double? height, inset, radius;
  const EstSegmented({super.key, required this.labels, required this.activeIndex, this.onChanged, this.height, this.inset, this.radius});

  @override
  Widget build(BuildContext context) {
    final corner = BorderRadius.circular(r(radius ?? WsDimens.radiusChip));
    return Container(
      height: formatHeight(height ?? WsDimens.proSegmentHeight),
      padding: EdgeInsets.all(formatWidth(inset ?? WsDimens.proSegmentInset)),
      decoration: BoxDecoration(color: WsColor.proSegmentTrack, borderRadius: corner),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                // `opaque` : sans lui, la moitié inactive de la piste ne reçoit pas le tap
                // là où il n'y a ni décoration ni glyphe.
                behavior: HitTestBehavior.opaque,
                onTap: onChanged == null ? null : () => onChanged!(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: i == activeIndex ? BoxDecoration(color: WsColor.proSegmentActive, borderRadius: corner) : null,
                  child: Text(
                    labels[i],
                    style: i == activeIndex ? WsText.proSegmentActive : WsText.proSegmentInactive,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Case pointillée « + » des photos et du logo. Flutter ne sait pas dessiner un contour en
/// tirets : on parcourt le tracé arrondi et on en extrait un segment sur deux.
class EstDashedAddBox extends StatelessWidget {
  final double side;
  final VoidCallback? onTap;
  const EstDashedAddBox({super.key, required this.side, this.onTap});

  @override
  Widget build(BuildContext context) => EstDashedBox(
        width: side,
        height: side,
        onTap: onTap,
        child: Icon(WsGlyphs.add, size: formatWidth(24), color: WsColor.textSecondary), // taille du +
      );
}

/// Contour pointillé autour d'un contenu libre ; [width] nul = toute la largeur disponible, [height] = hauteur minimale.
class EstDashedBox extends StatelessWidget {
  final double? width;
  final double height;
  final VoidCallback? onTap;
  final Widget child;
  const EstDashedBox({super.key, this.width, required this.height, this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedBorderPainter(radius: r(WsDimens.formRadius)),
          // Hauteur minimale : un message plus long que prévu agrandit la zone au lieu de déborder.
          child: Container(
            width: width == null ? double.infinity : formatWidth(width!),
            constraints: BoxConstraints(minHeight: formatHeight(height)),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      );
}

class _DashedBorderPainter extends CustomPainter {
  final double radius;
  const _DashedBorderPainter({required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = WsColor.proDashedBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = WsDimens.proDashWidth;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    const step = WsDimens.proDashLength + WsDimens.proDashGap;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += step) {
        final end = d + WsDimens.proDashLength;
        canvas.drawPath(metric.extractPath(d, end > metric.length ? metric.length : end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.radius != radius;
}
