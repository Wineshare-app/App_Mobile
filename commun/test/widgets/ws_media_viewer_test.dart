import 'package:commun/commun.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';

/// Contrôleur factice : aucune plateforme, `initialize` réussit ou échoue sur commande, tout est journalisé.
class _Fake extends VideoPlayerController {
  final List<String> log;
  final bool fails;
  _Fake(String source, this.log, {this.fails = false}) : super.networkUrl(Uri.parse(source));

  @override
  Future<void> initialize() async {
    log.add('init $dataSource');
    if (fails) throw PlatformException(code: 'VideoError', message: 'Source error');
  }

  // Le vrai `dispose` appelle la plateforme, absente ici.
  @override
  // ignore: must_call_super
  Future<void> dispose() async => log.add('dispose $dataSource');
}

const hls = 'https://stream.mux.com/PlayBack123.m3u8';
const direct = 'https://firebasestorage.googleapis.com/v0/b/b/o/posts%2Fu%2Fp.mp4?alt=media&token=t';

void main() {
  test('le premier flux qui s\'initialise est retenu, les suivants ne sont même pas créés', () async {
    final log = <String>[];
    final video = await openFirstPlayable([hls, direct], create: (s) => _Fake(s, log));
    expect(video?.dataSource, hls);
    expect(log, ['init $hls']);
  });

  test('HLS en échec (asset supprimé, réseau) : le fichier d\'origine prend le relais, le contrôleur raté est libéré', () async {
    final log = <String>[];
    final video = await openFirstPlayable([hls, direct], create: (s) => _Fake(s, log, fails: s == hls));
    expect(video?.dataSource, direct);
    expect(log, ['init $hls', 'dispose $hls', 'init $direct']);
  });

  test('aucune source lisible : null, tout est libéré (la visionneuse affiche son état d\'erreur)', () async {
    final log = <String>[];
    expect(await openFirstPlayable([hls, direct], create: (s) => _Fake(s, log, fails: true)), isNull);
    expect(log, ['init $hls', 'dispose $hls', 'init $direct', 'dispose $direct']);
    expect(await openFirstPlayable([], create: (s) => _Fake(s, log)), isNull);
  });

  test('un flux .m3u8 reçoit l\'indice HLS (Android), un fichier non', () {
    expect(networkVideoController(hls).formatHint, VideoFormat.hls);
    expect(networkVideoController(direct).formatHint, isNull);
    expect(networkVideoController(hls).dataSource, hls);
  });
}
