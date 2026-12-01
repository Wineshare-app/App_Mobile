import 'dart:io';
import 'package:chewie/chewie.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// Aperçu d'une vidéo capturée/choisie : lecture, refus > [maxVideo], fermer / valider. (Écran absent de la section Figma — gabarit du visionneur.)
class WsVideoPreview extends StatefulWidget {
  final File file;
  final String tooLongLabel;
  final Duration maxVideo;
  final VoidCallback onDone, onClose;
  const WsVideoPreview({super.key, required this.file, required this.tooLongLabel, required this.onDone, required this.onClose, this.maxVideo = const Duration(seconds: 60)});

  @override
  State<WsVideoPreview> createState() => _WsVideoPreviewState();
}

class _WsVideoPreviewState extends State<WsVideoPreview> {
  late final VideoPlayerController _video = VideoPlayerController.file(widget.file);
  ChewieController? _chewie;
  bool _tooLong = false;

  @override
  void initState() {
    super.initState();
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _tooLong = _video.value.duration.inSeconds > widget.maxVideo.inSeconds;
        _chewie = ChewieController(videoPlayerController: _video, autoPlay: true, looping: true, allowFullScreen: false);
      });
    });
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.black,
        body: SafeArea(
          child: Stack(children: [
            Center(child: _chewie == null ? const CircularProgressIndicator(color: WsColor.white) : AspectRatio(aspectRatio: _video.value.aspectRatio, child: Chewie(controller: _chewie!))),
            Positioned(top: formatHeight(8), left: formatWidth(16), child: IconButton(onPressed: widget.onClose, icon: const Icon(WsGlyphs.closeCircle, color: WsColor.white))),
            Positioned(top: formatHeight(8), right: formatWidth(16), child: IconButton(onPressed: _chewie == null || _tooLong ? null : widget.onDone, icon: Icon(WsGlyphs.tickCircle, color: _tooLong ? WsColor.cropperMuted : WsColor.white))),
            if (_tooLong)
              Positioned(bottom: formatHeight(32), left: 0, right: 0, child: Center(child: Container(padding: EdgeInsets.symmetric(horizontal: formatWidth(24), vertical: formatHeight(12)), decoration: BoxDecoration(color: WsColor.cameraChip, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))), child: Text(widget.tooLongLabel, style: WsText.cameraHint)))),
          ]),
        ),
      );
}
