import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:kosmos_chat/backend/provider/tchat_user_data.dart';
import 'package:kosmos_chat/frontend/widget/components/message_builder.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Constructeurs de bulles du chat : ceux du paquet, avec le vocal gardé par [SenderReadyAudio]. Fournir la carte REMPLACE
/// la valeur par défaut du paquet, d'où la reprise des quatre autres entrées.
Map<String, MessageBuilderCallback> chatMessageContentBuilders() => {
      ...const TchatMessageConfig().messageContentBuilders,
      'audio': (context, ref, message, tchat) => SenderReadyAudio(key: ValueKey('audio_ready_${message.id}'), message: message, tchat: tchat),
    };

/// Bulle vocale qui n'est construite que lorsque son expéditeur est chargé : `CustomVoiceTrack` lit l'expéditeur une
/// seule fois et fait `sender!` dans sa branche « audio prêt » ; sans expéditeur (chargement en cours ou échoué) la bulle
/// du paquet plantait (ErrorWidget rouge). Tant qu'il manque, on réserve la place et on demande le chargement, une fois.
class SenderReadyAudio extends ConsumerStatefulWidget {
  static const placeholderKey = Key('sender_ready_audio_placeholder');

  final MessageModel message;
  final TchatModel tchat;

  /// Constructeur du paquet, appelé quand l'expéditeur est présent (injectable pour les tests : l'audio est natif).
  final MessageBuilderCallback delegate;

  const SenderReadyAudio({super.key, required this.message, required this.tchat, this.delegate = MessageBuilder.audioBuilder});

  @override
  ConsumerState<SenderReadyAudio> createState() => _SenderReadyAudioState();
}

class _SenderReadyAudioState extends ConsumerState<SenderReadyAudio> {
  bool _requested = false;
  Timer? _recheck;

  bool get _senderLoaded => ref.read(tchatUserListProvider).getById(widget.message.senderId) != null;

  Future<void> _load() async {
    if (!mounted) return;
    try {
      await ref.read(tchatUserListProvider).addUserToList(widget.message.senderId);
    } catch (e) {
      // Pas de nouvelle demande de chargement : seule la liste est relue ci-dessous.
      debugPrint('expéditeur ${widget.message.senderId} non chargé: $e');
    }
    if (!mounted) return;
    // L'expéditeur peut entrer dans la liste SANS notification : l'écran de conversation du paquet le charge de son côté
    // (`loadUserData`), et `addUserToList` peut lever après l'avoir ajouté. On relit donc la liste.
    if (_senderLoaded) return setState(() {});
    // Relecture toutes les 500 ms pendant 10 s ; ensuite, l'espace réservé reste jusqu'à la prochaine reconstruction.
    var left = 20;
    _recheck = Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (_senderLoaded) {
        t.cancel();
        setState(() {});
      } else if (--left == 0) {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _recheck?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sender = ref.watch(tchatUserListProvider).getById(widget.message.senderId);
    if (sender != null) return widget.delegate(context, ref, widget.message, widget.tchat);
    if (!_requested) {
      _requested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
    // Taille bornée d'une bulle vocale ordinaire (avatar 44 + lecteur), jamais d'espace non borné.
    return SizedBox(key: SenderReadyAudio.placeholderKey, width: MediaQuery.sizeOf(context).width * .6, height: 48);
  }
}
