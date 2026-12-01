import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:video_player/video_player.dart';
import '../../models/post_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_glyphs.dart';

/// Visionneur plein écran (Figma « Photos & Videos » 477:9411/9412/9413, p.64) : fond noir, fermer en haut à droite,
/// partager en bas à droite, vidéo en paysage autorisé le temps du visionneur.
class WsMediaViewer extends StatefulWidget {
  final List<PostMedia> media;
  final int initialIndex;
  final VoidCallback onClose;
  final VoidCallback? onShare;
  const WsMediaViewer({super.key, required this.media, this.initialIndex = 0, required this.onClose, this.onShare});

  @override
  State<WsMediaViewer> createState() => _WsMediaViewerState();
}

class _WsMediaViewerState extends State<WsMediaViewer> {
  late final PageController _pages = PageController(initialPage: widget.initialIndex);

  @override
  void initState() {
    super.initState();
    if (widget.media.any((m) => m.type == PostMediaType.video)) SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  @override
  void dispose() {
    _pages.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.black,
        body: SafeArea(
          child: Stack(children: [
            PageView.builder(
              controller: _pages,
              itemCount: widget.media.length,
              itemBuilder: (_, i) {
                final m = widget.media[i];
                return m.type == PostMediaType.video
                    ? _Video(media: m)
                    : InteractiveViewer(
                        child: Center(
                          child: CachedNetworkImage(
                            imageUrl: m.url,
                            fit: BoxFit.contain,
                            errorWidget: (_, _, _) => const Center(child: Icon(Iconsax.gallery_slash, color: WsColor.white, size: 40)),
                          ),
                        ),
                      );
              },
            ),
            Positioned(top: formatHeight(8), right: formatWidth(16), child: _Round(icon: WsGlyphs.closeCircle, onTap: widget.onClose)),
            if (widget.onShare != null) Positioned(bottom: formatHeight(16), right: formatWidth(20), child: _Round(icon: WsGlyphs.exportArrow, onTap: widget.onShare!)),
          ]),
        ),
      );
}

class _Round extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Round({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        style: IconButton.styleFrom(backgroundColor: WsColor.overlay, fixedSize: Size(formatWidth(47), formatWidth(47))),
        icon: Icon(icon, color: WsColor.white, size: 24),
      );
}

/// Contrôleur réseau d'une source ; l'indice HLS est donné au flux Mux (Android devine le format d'après l'extension, l'indice l'impose).
VideoPlayerController networkVideoController(String source) =>
    VideoPlayerController.networkUrl(Uri.parse(source), formatHint: source.endsWith('.m3u8') ? VideoFormat.hls : null);

/// Ouvre la première source qui s'initialise : le flux HLS de Mux d'abord, le fichier d'origine si son initialisation échoue
/// (asset supprimé, réseau). Un contrôleur raté est libéré ; null si aucune source n'est lisible.
@visibleForTesting
Future<VideoPlayerController?> openFirstPlayable(List<String> sources, {VideoPlayerController Function(String source) create = networkVideoController}) async {
  for (final source in sources) {
    final video = create(source);
    try {
      await video.initialize();
      return video;
    } catch (_) {
      await video.dispose();
    }
  }
  return null;
}

class _Video extends StatefulWidget {
  final PostMedia media;
  const _Video({required this.media});
  @override
  State<_Video> createState() => _VideoState();
}

class _VideoState extends State<_Video> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    openFirstPlayable(widget.media.videoSources).then((video) {
      if (!mounted) {
        video?.dispose();
        return;
      }
      if (video == null) return setState(() => _failed = true);
      setState(() {
        _video = video;
        _chewie = ChewieController(videoPlayerController: video, autoPlay: true, looping: false, allowFullScreen: false, allowMuting: true);
      });
    });
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      final thumbnailUrl = widget.media.thumbnailUrl;
      return Stack(fit: StackFit.expand, alignment: Alignment.center, children: [
        if (thumbnailUrl != null) CachedNetworkImage(imageUrl: thumbnailUrl, fit: BoxFit.contain),
        const Center(child: Icon(Iconsax.video_slash, color: WsColor.white, size: 40)),
      ]);
    }
    if (_chewie == null) return const Center(child: CircularProgressIndicator(color: WsColor.white));
    return Center(child: AspectRatio(aspectRatio: _video!.value.aspectRatio, child: Chewie(controller: _chewie!)));
  }
}
