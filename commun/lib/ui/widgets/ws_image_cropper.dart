import 'dart:io';
import 'dart:typed_data';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// « Recadrer votre image » (Figma 477:9449) : ratio [aspectRatio] (carré 1:1 par défaut), grille, Recadrer / Orientation (90°), fermer / valider.
class WsImageCropper extends StatefulWidget {
  final File source;
  final String title, cropLabel, rotateLabel;
  final void Function(File cropped) onDone;
  final VoidCallback onClose;

  /// Largeur / hauteur du cadre. Pour une publication : celui du fil d'actualité (voir [WsDimens.feedMediaAspect]), pour que le recadrage
  /// montre exactement ce que les lecteurs verront.
  final double aspectRatio;
  const WsImageCropper({super.key, required this.source, required this.title, required this.cropLabel, required this.rotateLabel, required this.onDone, required this.onClose, this.aspectRatio = 1});

  @override
  State<WsImageCropper> createState() => _WsImageCropperState();
}

class _WsImageCropperState extends State<WsImageCropper> {
  final _crop = CropController();
  Uint8List? _bytes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.source.readAsBytes().then((b) {
      if (mounted) setState(() => _bytes = b);
    });
  }

  Future<void> _rotate() async {
    final b = _bytes;
    if (b == null || _busy) return;
    setState(() => _busy = true);
    final decoded = img.decodeImage(b);
    if (decoded != null) {
      final rotated = Uint8List.fromList(img.encodeJpg(img.copyRotate(decoded, angle: 90), quality: 92));
      if (mounted) {
        setState(() => _bytes = rotated);
        // Le widget Crop ne relit pas son image sur un simple rebuild (pas de didUpdateWidget) :
        // sans ce set via le controller, _crop() recadre l'image d'origine malgré l'aperçu tourné.
        _crop.image = rotated;
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _onCropped(CropResult result) async {
    switch (result) {
      case CropSuccess(:final croppedImage):
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/crop_${DateTime.now().millisecondsSinceEpoch}.jpg');
        final decoded = img.decodeImage(croppedImage);
        await file.writeAsBytes(decoded == null ? croppedImage : img.encodeJpg(decoded, quality: 85));
        widget.onDone(file);
      case CropFailure():
        if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.black,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: formatWidth(20), vertical: formatHeight(12)),
              child: Row(children: [
                IconButton(onPressed: widget.onClose, icon: const Icon(WsGlyphs.closeCircle, color: WsColor.white)),
                Expanded(child: Text(widget.title, style: WsText.cropperTitle, textAlign: TextAlign.center)),
                IconButton(
                  onPressed: _busy || _bytes == null ? null : () {
                    setState(() => _busy = true);
                    _crop.crop();
                  },
                  icon: _busy ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: WsColor.white)) : const Icon(WsGlyphs.tickCircle, color: WsColor.white),
                ),
              ]),
            ),
            Expanded(
              child: _bytes == null
                  ? const Center(child: CircularProgressIndicator(color: WsColor.white))
                  : Crop(
                      controller: _crop,
                      image: _bytes!,
                      aspectRatio: widget.aspectRatio,
                      initialRectBuilder: InitialRectBuilder.withSizeAndRatio(size: .95, aspectRatio: widget.aspectRatio),
                      baseColor: WsColor.black,
                      maskColor: WsColor.overlay,
                      radius: 0,
                      onCropped: _onCropped,
                      cornerDotBuilder: (size, edge) => const SizedBox.shrink(),
                    ),
            ),
            Container(
              height: formatHeight(WsDimens.cropperPanel),
              decoration: BoxDecoration(color: WsColor.cropperPanel, borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.formRadius)))),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(widget.aspectRatio == 1 ? '1:1' : widget.aspectRatio.toStringAsFixed(2).replaceAll('.', ',') + ':1', style: WsText.cropperRatio),
                sh(12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _Tool(icon: WsGlyphs.crop, label: widget.cropLabel, active: true, onTap: null),
                  _Tool(icon: WsGlyphs.rotate, label: widget.rotateLabel, active: false, onTap: _rotate),
                ]),
              ]),
            ),
          ]),
        ),
      );
}

class _Tool extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;
  const _Tool({required this.icon, required this.label, required this.active, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: active ? WsColor.white : WsColor.cropperMuted, size: 24),
          sh(4),
          Text(label, style: active ? WsText.cropperTool : WsText.cropperToolMuted),
        ]),
      );
}
