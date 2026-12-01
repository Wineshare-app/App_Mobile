import 'dart:ui' as ui;

import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wineshare/view/page/explore/explore_dimens.dart';

/// Couleur de l'épingle : vert = abonné (Premium), gris = autre.
Color pinColor({required bool premium}) => premium ? WsColor.primaryFeed : WsColor.postDescription;

/// Ordre d'empilement des marqueurs : les abonnés au-dessus des autres, le marqueur sélectionné au-dessus de tous.
int pinZIndex({required bool premium, required bool selected}) => selected ? 2 : (premium ? 1 : 0);

/// Épingles de la carte d'Explorer (p-044, CDC p.8 : couleur selon abonné / non abonné) :
/// goutte + verre dessinés une fois, sans asset. Vert = Premium, gris = autre ; sélectionnée =
/// verre jaune et halo. 4 variantes en cache par densité d'écran.
abstract class ExplorePins {
  static final Map<String, BitmapDescriptor> _cache = {};

  static Future<BitmapDescriptor> of({required bool premium, required bool selected, required double dpr}) async {
    final key = '$premium-$selected-$dpr';
    return _cache[key] ??= await _draw(
      pin: pinColor(premium: premium),
      glass: selected ? WsColor.star : WsColor.white,
      halo: selected,
      dpr: dpr,
    );
  }

  static Future<BitmapDescriptor> _draw({required Color pin, required Color glass, required bool halo, required double dpr}) async {
    const w = ExploreDimens.pinWidth, h = ExploreDimens.pinHeight;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(dpr);
    const radius = w / 2 - 4; // marge pour le halo
    const center = Offset(w / 2, radius + 4);
    if (halo) {
      canvas.drawCircle(center, radius + 3, Paint()
        ..color = WsColor.star.withValues(alpha: .45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }
    final drop = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..moveTo(center.dx - radius * .6, center.dy + radius * .75)
      ..lineTo(w / 2, h - 2)
      ..lineTo(center.dx + radius * .6, center.dy + radius * .75)
      ..close();
    canvas.drawPath(drop, Paint()..color = pin);

    const icon = WsGlyphs.glass;
    final glyph = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: WsText.regular(radius * 1.1, color: glass).copyWith(fontFamily: icon.fontFamily, package: icon.fontPackage),
      ),
    )..layout();
    glyph.paint(canvas, center - Offset(glyph.width / 2, glyph.height / 2));

    final image = await recorder.endRecording().toImage((w * dpr).round(), (h * dpr).round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: w, height: h);
  }
}
