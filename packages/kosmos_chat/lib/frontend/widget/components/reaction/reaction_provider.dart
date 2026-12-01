import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/backend/kosmos_chat_backend.dart';

/// Provider pour gérer l'état des réactions et de l'overlay
final reactionOverlayProvider =
    ChangeNotifierProvider<ReactionOverlayNotifier>((ref) {
  return ReactionOverlayNotifier();
});

/// État de l'overlay de réactions
class ReactionOverlayState {
  final bool isVisible;
  final MessageModel? targetMessage;
  final TchatModel? tchat;
  final GlobalKey? messageKey;
  final Offset? overlayPosition;
  final bool showAbove;
  final MainAxisAlignment alignment;

  const ReactionOverlayState({
    this.isVisible = false,
    this.targetMessage,
    this.tchat,
    this.messageKey,
    this.overlayPosition,
    this.showAbove = true,
    this.alignment = MainAxisAlignment.start,
  });

  ReactionOverlayState copyWith({
    bool? isVisible,
    MessageModel? targetMessage,
    TchatModel? tchat,
    GlobalKey? messageKey,
    Offset? overlayPosition,
    bool? showAbove,
    MainAxisAlignment? alignment,
  }) {
    return ReactionOverlayState(
      isVisible: isVisible ?? this.isVisible,
      targetMessage: targetMessage ?? this.targetMessage,
      tchat: tchat ?? this.tchat,
      messageKey: messageKey ?? this.messageKey,
      overlayPosition: overlayPosition ?? this.overlayPosition,
      showAbove: showAbove ?? this.showAbove,
      alignment: alignment ?? this.alignment,
    );
  }
}

/// Notifier pour gérer les réactions
class ReactionOverlayNotifier extends ChangeNotifier {
  ReactionOverlayState _state = const ReactionOverlayState();
  ReactionOverlayState get state => _state;

  /// Ouvre l'overlay de réactions pour un message
  void showOverlay({
    required MessageModel message,
    required TchatModel tchat,
    required GlobalKey messageKey,
    required BuildContext context,
    required bool fromMe,
  }) {
    // Calculer la position de l'overlay
    final RenderBox? renderBox =
        messageKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final size = renderBox.size;
    final position = renderBox.localToGlobal(Offset.zero);
    final screenSize = MediaQuery.of(context).size;

    // Déterminer si l'overlay doit être au-dessus ou en dessous
    // Si le message est dans le tiers supérieur de l'écran, afficher en dessous
    final bool showAbove = position.dy > screenSize.height * 0.25;

    // Calculer la position Y de l'overlay
    double overlayY;
    if (showAbove) {
      overlayY = position.dy - 60; // Au-dessus du message
    } else {
      overlayY = position.dy + size.height + 8; // En dessous du message
    }

    // Déterminer l'alignement horizontal
    // Largeur de l'overlay (6 emojis * ~44px + padding)
    const double overlayWidth = 300;
    MainAxisAlignment alignment;
    double overlayX;

    // Centrer l'overlay sur le message
    final messageCenter = position.dx + (size.width / 2);
    overlayX = messageCenter - (overlayWidth / 2);

    // S'assurer que l'overlay ne dépasse pas les bords de l'écran
    const double margin = 12;
    if (overlayX + overlayWidth > screenSize.width - margin) {
      overlayX = screenSize.width - overlayWidth - margin;
    }
    if (overlayX < margin) {
      overlayX = margin;
    }

    alignment = fromMe ? MainAxisAlignment.center : MainAxisAlignment.start;

    _state = _state.copyWith(
      isVisible: true,
      targetMessage: message,
      tchat: tchat,
      messageKey: messageKey,
      overlayPosition: Offset(overlayX, overlayY),
      showAbove: showAbove,
      alignment: alignment,
    );
    notifyListeners();
  }

  /// Ferme l'overlay de réactions
  void hideOverlay() {
    _state = const ReactionOverlayState();
    notifyListeners();
  }

  /// Vérifie si l'utilisateur a déjà réagi avec cet emoji
  bool hasUserReacted(String emoji, String userId) {
    if (_state.targetMessage == null) return false;
    final reactions = _state.targetMessage!.reactions;
    final reaction = reactions.firstWhereOrNull((r) => r.emoji == emoji);
    return reaction?.userIds.contains(userId) ?? false;
  }
}
