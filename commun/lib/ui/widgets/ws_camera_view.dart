import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/post_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import 'ws_empty_state.dart';

class WsCameraLabels {
  final String photo, video, hint, unavailableTitle, unavailableMessage, settings;
  const WsCameraLabels({required this.photo, required this.video, required this.hint, required this.unavailableTitle, required this.unavailableMessage, required this.settings});
}

/// U5.1 (Figma 477:5977) : aperçu plein écran, PHOTO/VIDÉO, obturateur 74, retourner, galerie, fermer, info → bulle.
class WsCameraView extends StatefulWidget {
  final WsCameraLabels labels;
  final void Function(File file, PostMediaType type) onCaptured;
  final VoidCallback onGallery, onClose, onOpenSettings;
  final VoidCallback? onError;
  final Duration maxVideo;
  const WsCameraView({super.key, required this.labels, required this.onCaptured, required this.onGallery, required this.onClose, required this.onOpenSettings, this.onError, this.maxVideo = const Duration(seconds: 60)});

  @override
  State<WsCameraView> createState() => _WsCameraViewState();
}

class _WsCameraViewState extends State<WsCameraView> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _index = 0;
  bool _video = false, _recording = false, _busy = false, _showHint = false, _denied = false;
  Timer? _timer;
  int _elapsed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    if (mounted) setState(() => _denied = false);
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw StateError('no camera');
      await _open(_index);
    } on CameraException catch (e) {
      if (mounted) setState(() => _denied = e.code.contains('Denied') || e.code.contains('Access'));
    } catch (_) {
      if (mounted) setState(() => _denied = true);
    }
  }

  Future<void> _open(int index) async {
    final old = _controller;
    final c = CameraController(_cameras[index], ResolutionPreset.medium, enableAudio: true, imageFormatGroup: ImageFormatGroup.jpeg);
    await c.initialize();
    if (!mounted) {
      await c.dispose();
      return;
    }
    setState(() {
      _controller = c;
      _index = index;
    });
    await old?.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.resumed && c == null) {
      _init();
      return;
    }
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _timer?.cancel();
      _elapsed = 0;
      if (_recording) setState(() => _recording = false);
      c.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _open(_index);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _shutter() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _busy) return;
    if (!_video) {
      setState(() => _busy = true);
      try {
        final x = await c.takePicture();
        widget.onCaptured(File(x.path), PostMediaType.photo);
      } on CameraException catch (e) {
        debugPrint('camera: $e');
        widget.onError?.call();
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (!_recording) {
      setState(() => _busy = true);
      try {
        await c.startVideoRecording();
        _elapsed = 0;
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _elapsed++);
          if (_elapsed >= widget.maxVideo.inSeconds) _stop();
        });
        if (mounted) setState(() => _recording = true);
      } on CameraException catch (e) {
        debugPrint('camera: $e');
        widget.onError?.call();
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } else {
      await _stop();
    }
  }

  Future<void> _stop() async {
    final c = _controller;
    if (c == null || _busy || !c.value.isRecordingVideo) return;
    setState(() => _busy = true);
    _timer?.cancel();
    try {
      final x = await c.stopVideoRecording();
      if (mounted) setState(() => _recording = false);
      widget.onCaptured(File(x.path), PostMediaType.video);
    } on CameraException catch (e) {
      debugPrint('camera: $e');
      widget.onError?.call();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [WsColor.cameraBgTop, WsColor.cameraBgBottom])),
      child: SafeArea(
        child: _denied
            ? WsEmptyState(icon: Iconsax.camera_slash, title: widget.labels.unavailableTitle, message: widget.labels.unavailableMessage, actionLabel: widget.labels.settings, onAction: widget.onOpenSettings, titleColor: WsColor.white)
            : Stack(fit: StackFit.expand, children: [
                if (c != null && c.value.isInitialized) Center(child: CameraPreview(c)) else const Center(child: CircularProgressIndicator(color: WsColor.white)),
                Positioned(
                  top: formatHeight(14), left: formatWidth(16), right: formatWidth(16),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _Icon(WsGlyphs.closeCircle, onTap: widget.onClose),
                    _Icon(WsGlyphs.infoCircle, onTap: () => setState(() => _showHint = !_showHint)),
                  ]),
                ),
                if (_showHint)
                  Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: formatWidth(24), vertical: formatHeight(12)),
                      decoration: BoxDecoration(color: WsColor.cameraChip, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
                      child: Text(widget.labels.hint, style: WsText.cameraHint, textAlign: TextAlign.center),
                    ),
                  ),
                if (_recording)
                  Positioned(top: formatHeight(60), left: 0, right: 0, child: Center(child: Text('${_elapsed ~/ 60}:${(_elapsed % 60).toString().padLeft(2, '0')}', style: WsText.cameraChip))),
                Positioned(
                  bottom: formatHeight(140), left: 0, right: 0,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _Chip(widget.labels.photo, active: !_video, onTap: _recording ? null : () => setState(() => _video = false)),
                    sw(8),
                    _Chip(widget.labels.video, active: _video, onTap: _recording ? null : () => setState(() => _video = true)),
                  ]),
                ),
                Positioned(
                  bottom: formatHeight(48), left: formatWidth(35.5), right: formatWidth(35.5),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.center, children: [
                    GestureDetector(
                      onTap: _recording ? null : widget.onGallery,
                      child: Container(
                        width: formatWidth(WsDimens.cameraButton), height: formatWidth(WsDimens.cameraButton),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(r(WsDimens.cameraThumbRadius)), border: Border.all(color: WsColor.white, width: 2)),
                        child: const Icon(Iconsax.gallery, color: WsColor.white),
                      ),
                    ),
                    GestureDetector(
                      onTap: _shutter,
                      child: Container(
                        width: formatWidth(WsDimens.shutter), height: formatWidth(WsDimens.shutter),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: _recording ? WsColor.recording : WsColor.white, border: Border.all(color: WsColor.shutterRing, width: WsDimens.shutterBorder)),
                        child: _busy ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2, color: WsColor.navy)) : null,
                      ),
                    ),
                    GestureDetector(
                      onTap: _cameras.length > 1 && !_recording ? () => _open((_index + 1) % _cameras.length) : null,
                      child: Container(
                        width: formatWidth(WsDimens.cameraButton), height: formatWidth(WsDimens.cameraButton),
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: WsColor.cameraFlip),
                        child: const Icon(WsGlyphs.refresh, color: WsColor.white),
                      ),
                    ),
                  ]),
                ),
              ]),
      ),
    );
  }
}

class _Icon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Icon(this.icon, {required this.onTap});
  @override
  Widget build(BuildContext context) => IconButton(onPressed: onTap, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: Icon(icon, color: WsColor.white, size: 24));
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback? onTap;
  const _Chip(this.label, {required this.active, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(12), vertical: formatHeight(4)),
          decoration: BoxDecoration(color: active ? WsColor.cameraChip : null, borderRadius: BorderRadius.circular(r(WsDimens.cameraChipRadius))),
          child: Text(label.toUpperCase(), style: WsText.cameraChip),
        ),
      );
}
