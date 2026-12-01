// ignore_for_file: depend_on_referenced_packages
// Flutter imports:

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

// Package imports:
import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Project imports:
import 'package:core_kosmos/core_kosmos.dart';
import 'package:kosmos_chat/backend/kosmos_chat_backend.dart';
import 'package:kosmos_chat/backend/provider/tchat_user_data.dart';
import 'package:kosmos_chat/frontend/theme/message_box.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Controllers de lecture actuellement vivants, par message id. Sert à mettre en
/// pause les autres quand on lance une lecture.
Map<String, PlayerController> playerList = {};

// Separate widget for waveform to prevent reloading on parent setState
class WaveformPlayer extends StatefulWidget {
  final PlayerController playerController;
  final List<double> waveformData;
  final bool fromWeb;
  final bool fromMe;
  final bool isFullPlayed;
  final MessageBoxThemeData theme;
  final double width;

  const WaveformPlayer({
    Key? key,
    required this.playerController,
    required this.waveformData,
    required this.fromWeb,
    required this.fromMe,
    required this.isFullPlayed,
    required this.theme,
    required this.width,
  }) : super(key: key);

  @override
  State<WaveformPlayer> createState() => _WaveformPlayerState();
}

class _WaveformPlayerState extends State<WaveformPlayer> {
  @override
  Widget build(BuildContext context) {
    return AudioFileWaveforms(
      // On fournit toujours les samples explicitement (extraits + cachés en
      // amont) : AudioFileWaveforms les dessine sans dépendre de l'extraction
      // interne du controller (qui ne marche plus de façon fiable en 2.0.x).
      waveformData: widget.waveformData,
      animationDuration: const Duration(milliseconds: 500),
      playerWaveStyle: PlayerWaveStyle(
        fixedWaveColor: widget.fromMe
            ? (widget.theme.meAudioBackTrackColor ?? Colors.white)
            : (widget.theme.otherAudioBackTrackColor ??
                DefaultColor.darkBlue.withOpacity(.07)),
        liveWaveColor: widget.fromMe
            ? (widget.theme.meAudioColor ?? Colors.white)
            : (widget.isFullPlayed)
                ? (widget.theme.otherAudioFullReadColor ??
                    DefaultColor.darkBlue)
                : (widget.theme.otherAudioReadColor ?? DefaultColor.darkBlue),
      ),
      size: Size(widget.width, formatHeight(20)),
      playerController: widget.playerController,
      waveformType: WaveformType.fitWidth,
    );
  }
}

/// Données légères d'un message audio (sans player) : durée + samples waveform.
typedef AudioData = ({Duration duration, List<double> waveform, String? path});

/// Télécharge l'audio (caché sur disque) et fournit durée + waveform.
///
/// IMPORTANT (perf + crash) :
/// - On ne garde PAS de [PlayerController] prêt par message : un controller
///   temporaire extrait durée + samples puis est libéré immédiatement. Avant,
///   chaque message gardait un ExoPlayer vivant -> AudioFlinger saturait
///   (`AudioTrack init failed -12`) -> crash natif d'audio_waveforms.
/// - La waveform extraite est PERSISTÉE dans un fichier `<audio>.wf`. À la
///   réouverture / au redémarrage de l'app, on la relit (instantané) au lieu de
///   la ré-extraire -> plus de "loader" à la place du bouton play.
final audioProvider =
    FutureProvider.family<AudioData, ({String? url, String? relativePath})>(
        (ref, item) async {
  try {
    final path = await ImageFileController.downloadFileAndSaveLocally(
        Uri.parse(item.url!), item.relativePath!);
    if (path == null) {
      return (duration: Duration.zero, waveform: const <double>[], path: null);
    }

    // Cache persistant de la waveform/durée.
    final wfFile = File("$path.wf");
    if (await wfFile.exists()) {
      try {
        final cached = jsonDecode(await wfFile.readAsString());
        return (
          duration: Duration(milliseconds: (cached["d"] as num).toInt()),
          waveform: (cached["w"] as List)
              .map((e) => (e as num).toDouble())
              .toList(),
          path: path,
        );
      } catch (_) {
        // cache corrompu -> on ré-extrait
      }
    }

    // 1ère fois : extraction via un controller temporaire, libéré aussitôt.
    final tmp = PlayerController();
    int durationMs = 0;
    List<double> waveform = const <double>[];
    try {
      await tmp.preparePlayer(
        path: path,
        noOfSamples: 30,
        shouldExtractWaveform: false,
      );
      durationMs = await tmp.getDuration();
      waveform = await tmp.waveformExtraction
          .extractWaveformData(path: path, noOfSamples: 30);
    } catch (e) {
      printExcept(e);
    } finally {
      // NE PAS appeler dispose() : il fait stopWaveformExtraction() qui plante
      // ("codec is released already") — l'extracteur s'est déjà libéré après
      // extractWaveformData. release() libère l'ExoPlayer, c'est suffisant.
      try {
        await tmp.release();
      } catch (_) {}
    }

    // Persiste (sauf échec total) pour éviter toute ré-extraction ultérieure.
    if (durationMs > 0) {
      try {
        await wfFile.writeAsString(jsonEncode({"d": durationMs, "w": waveform}));
      } catch (_) {}
    }

    return (
      duration: Duration(milliseconds: durationMs),
      waveform: waveform,
      path: path,
    );
  } catch (e) {
    printExcept(e);
    return (duration: Duration.zero, waveform: const <double>[], path: null);
  }
});

class CustomVoiceTrack extends StatefulHookConsumerWidget {
  final String audioSrc;
  final MessageModel message;
  final TchatModel tchat;

  final MessageBoxThemeData theme;

  const CustomVoiceTrack({
    super.key,
    required this.audioSrc,
    required this.message,
    required this.tchat,
    required this.theme,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _CustomVoiceTrackState();
}

class _CustomVoiceTrackState extends ConsumerState<CustomVoiceTrack> {
  late final bool fromMe =
      widget.message.senderId == FirebaseAuth.instance.currentUser!.uid;
  late final SocialUser? sender = ref
      .read(tchatUserListProvider)
      .userList
      .firstWhereOrNull((e) => e.id == widget.message.senderId);

  /// Player de LECTURE, créé une fois (léger tant qu'il n'est pas préparé) et
  /// préparé seulement au 1er tap play (lazy) -> aucun ExoPlayer pour les
  /// messages qu'on ne joue pas.
  late final PlayerController _player = PlayerController();
  bool _prepared = false;
  bool _completed = false;
  String? _path;

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<void>? _completionSub;

  bool? isPlaying = false;

  late bool isAlreadyPlayer =
      (widget.message.metadata["playedBy"] as List<dynamic>?)
              ?.contains(FirebaseAuth.instance.currentUser!.uid) ??
          false;
  late bool isFullPlayed =
      (widget.message.metadata["fullReadBy"] as List<dynamic>?)
              ?.contains(FirebaseAuth.instance.currentUser!.uid) ??
          false;

  @override
  void initState() {
    super.initState();
    // Listeners posés UNE seule fois (avant ils étaient dans build -> un
    // nouveau listener à chaque rebuild = fuite + multi-déclenchements).
    _stateSub = _player.onPlayerStateChanged.listen((event) {
      final playing = event == PlayerState.playing;
      if (mounted && playing != isPlaying) {
        setState(() => isPlaying = playing);
      }
    });
    _completionSub = _player.onCompletion.listen((_) async {
      // Fin de lecture (FinishMode.pause => player en pause à la fin) : on note
      // qu'il faut revenir à 0 au prochain play (sinon il repart de la fin).
      _completed = true;
      if (isFullPlayed) return;
      if (mounted) setState(() => isFullPlayed = true);
      await FirebaseFirestore.instance
          .collection("tchat")
          .doc(widget.tchat.id!)
          .collection("messages")
          .doc(widget.message.id)
          .update({
        "metadata.fullReadBy":
            FieldValue.arrayUnion([FirebaseAuth.instance.currentUser!.uid]),
      });
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _completionSub?.cancel();
    if (widget.message.id != null) playerList.remove(widget.message.id);
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.message.media;
    // Audio en cours d'envoi (pas encore uploadé) ou échoué : pas d'URL
    // jouable → squelette (spinner si envoi en cours, play grisé sinon).
    if (media == null || media.isEmpty || media.first.mediaUrl == null) {
      return _buildAudioSkeleton(context,
          loading: widget.message.sendStatus != "failed");
    }
    return ref
        .watch(audioProvider((
          url: media.first.mediaUrl,
          relativePath: media.first.mediaRelativePath,
        )))
        .when(
      data: (data) {
        _path = data.path;
        if (data.duration == Duration.zero || data.path == null) {
          // Audio résolu mais vide/échoué : squelette (play grisé, sans spinner).
          return _buildAudioSkeleton(context, loading: false);
        }
        return Row(
          mainAxisSize: MainAxisSize.max,
          children: [
            if (fromMe) ...[
              _buildImageSender(),
              sw(14),
            ],
            _buildPlayer(context, data.duration, data.waveform),
            if (!fromMe) ...[
              sw(14),
              _buildImageSender(),
            ],
          ],
        );
      },
      error: (_, __) {
        return _buildAudioSkeleton(context, loading: true);
      },
      loading: () {
        return _buildAudioSkeleton(context, loading: true);
      },
    );
  }

  Widget _buildImageSender() {
    return Container(
      width: formatWidth(44),
      height: formatWidth(44),
      decoration:
          const BoxDecoration(color: Colors.grey, shape: BoxShape.circle),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      child: sender!.userProfileImage?.compressedUrl != null ||
              sender!.userProfileImage?.url != null ||
              sender!.profileImage != null
          ? CachedNetworkImage(
              imageUrl: sender!.userProfileImage?.compressedUrl ??
                  sender!.userProfileImage?.url ??
                  sender!.profileImage!,
              fit: BoxFit.cover,
              placeholder: (_, __) {
                return Image.asset(
                  "assets/images/img_user_profil.png",
                  fit: BoxFit.cover,
                );
              },
              errorWidget: (_, __, ___) {
                return Image.asset(
                  "assets/images/img_user_profil.png",
                  fit: BoxFit.cover,
                );
              },
            )
          : Image.asset(
              "assets/images/img_user_profil.png",
              fit: BoxFit.cover,
            ),
    );
  }

  /// Squelette "WhatsApp" affiché pendant le téléchargement/préparation de
  /// l'audio (et en cas d'échec) — même layout que le player chargé pour une
  /// transition fluide. `loading` => spinner ; sinon => play grisé.
  Widget _buildAudioSkeleton(BuildContext context, {required bool loading}) {
    double w = MediaQuery.of(context).size.width * .42 -
        (widget.tchat.isGroup ? formatWidth(28) : 0);

    final Color controlColor = fromMe
        ? (widget.theme.meAudioColor ?? Colors.white)
        : (widget.theme.otherAudioReadColor ?? DefaultColor.darkBlue);

    final Widget control = loading
        ? SizedBox(
            width: formatWidth(23),
            height: formatWidth(23),
            child: Padding(
              padding: EdgeInsets.all(formatWidth(2.5)),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(controlColor),
              ),
            ),
          )
        : SvgPicture.asset(
            "assets/svg/ic_play.svg",
            package: "kosmos_chat",
            color: controlColor.withOpacity(.4),
            width: formatWidth(23),
          );

    final Widget avatar = sender != null
        ? _buildImageSender()
        : Container(
            width: formatWidth(44),
            height: formatWidth(44),
            decoration:
                const BoxDecoration(color: Colors.grey, shape: BoxShape.circle),
          );

    final Widget player = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        control,
        sw(7.5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sh(11),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [sw(9.5), _placeholderWaveform(w)],
            ),
            Text(
              "0:00",
              style: fromMe
                  ? widget.theme.meAudioTrackTextStyle
                  : widget.theme.otherAudioTrackTextStyle,
            ),
          ],
        ),
      ],
    );

    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        if (fromMe) ...[avatar, sw(14)],
        player,
        if (!fromMe) ...[sw(14), avatar],
      ],
    );
  }

  /// Barres grises statiques en attendant la vraie waveform.
  Widget _placeholderWaveform(double width) {
    final Color barColor = fromMe
        ? Colors.white.withOpacity(.55)
        : DefaultColor.darkBlue.withOpacity(.13);
    const heights = <double>[
      7, 11, 15, 9, 13, 17, 10, 8, 14, 12, 6, 16, 11, 9, 13, 8
    ];
    return SizedBox(
      width: width,
      height: formatHeight(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(
          28,
          (i) => Container(
            width: 2,
            height: heights[i % heights.length],
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }

  /// Prépare (si besoin) puis joue / met en pause. Le player n'est préparé
  /// qu'ici (lazy) -> pas d'ExoPlayer tant qu'on n'a pas tapé play.
  Future<void> _togglePlay() async {
    if (_path == null) return;

    if (_player.playerState == PlayerState.playing) {
      await _player.pausePlayer();
      return;
    }

    // Met en pause les autres lectures en cours.
    for (final e in playerList.values) {
      if (e != _player && e.playerState == PlayerState.playing) {
        await e.pausePlayer();
      }
    }

    if (!_prepared) {
      try {
        await _player.preparePlayer(
          path: _path!,
          noOfSamples: 30,
          shouldExtractWaveform: false,
        );
        // finishMode posé UNE fois ici, AVANT tout startPlayer (et awaité) :
        // avant, setFinishMode + startPlayer partaient en parallèle non-awaités
        // -> course native sur le même playerKey -> 1er startPlayer renvoyait
        // false ("Failed to start player") -> il fallait re-taper. Séquentiel = OK.
        await _player.setFinishMode(finishMode: FinishMode.pause);
        _prepared = true;
        if (widget.message.id != null) {
          playerList[widget.message.id!] = _player;
        }
      } catch (e) {
        printExcept(e);
        return;
      }
    }

    try {
      // Relecture après une fin : on rembobine à 0 (le player est en pause à la
      // fin du fichier, startPlayer seul ne rejouerait rien).
      if (_completed) {
        await _player.seekTo(0);
        _completed = false;
      }
      await _player.startPlayer();
    } catch (e) {
      printExcept(e);
      return;
    }

    // Marqué "écouté" APRÈS le démarrage de la lecture. Avant, l'update Firestore
    // (playedBy) partait dès le tap -> snapshot re-émis -> rebuild de la liste
    // pendant prepare/start -> 1ère lecture perdue côté destinataire (2 taps).
    if (!isAlreadyPlayer) {
      if (mounted) setState(() => isAlreadyPlayer = true);
      FirebaseFirestore.instance
          .collection("tchat")
          .doc(widget.tchat.id!)
          .collection("messages")
          .doc(widget.message.id)
          .update({
        "metadata.playedBy":
            FieldValue.arrayUnion([FirebaseAuth.instance.currentUser!.uid]),
      });
    }
  }

  Widget _buildPlayer(
      BuildContext context, Duration duration, List<double> waveform) {
    double w = MediaQuery.of(context).size.width * .42 -
        (widget.tchat.isGroup ? formatWidth(28) : 0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: _togglePlay,
          child: widget.theme.messageAudioControl
                  ?.call(fromMe, isPlaying ?? false) ??
              SvgPicture.asset(
                "assets/svg/ic_${isPlaying == true ? "pause" : "play"}.svg",
                package: "kosmos_chat",
                color: fromMe
                    ? (widget.theme.meAudioColor ?? Colors.white)
                    : (isFullPlayed
                        ? widget.theme.otherAudioColor
                        : isAlreadyPlayer
                            ? widget.theme.otherAudioFullReadColor
                            : widget.theme.otherAudioReadColor),
                width: formatWidth(23),
              ),
        ),
        sw(7.5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sh(11),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                sw(9.5),
                WaveformPlayer(
                  key: widget.message.id != null
                      ? ValueKey(widget.message.id)
                      : null,
                  playerController: _player,
                  waveformData: waveform,
                  fromWeb: widget.message.fromWeb,
                  fromMe: fromMe,
                  isFullPlayed: isFullPlayed,
                  theme: widget.theme,
                  width: w,
                ),
              ],
            ),
            Text(
              "${duration.inMinutes}:${duration.inSeconds.remainder(60).toString().padLeft(2, '0')}",
              style: fromMe
                  ? widget.theme.meAudioTrackTextStyle
                  : widget.theme.otherAudioTrackTextStyle,
            )
          ],
        ),
      ],
    );
  }
}
