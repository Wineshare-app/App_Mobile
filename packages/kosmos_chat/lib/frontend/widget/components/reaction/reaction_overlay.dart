import 'dart:ui';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Widget d'overlay pour les réactions.
/// Utilise un Portal/Overlay pour éviter les problèmes de z-index.
class ReactionOverlayWidget extends HookConsumerWidget {
  final Widget child;

  const ReactionOverlayWidget({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlayState = ref.watch(reactionOverlayProvider).state;
    final config = getTchatFrontEndConfig().message.reactionConfig;
    final MessageBoxThemeData themeData = loadThemeData(
      null,
      "message_box",
      () => kDefaultMessageBoxThemeData,
      isDark: ref.watch(isDarkModeProvider).isDarkMode,
    );

    final blurSigma =
        themeData.reactionOverlayBlurSigma ?? config.backgroundBlurSigma;
    final bgColor = themeData.reactionOverlayBackgroundColor ??
        config.overlayBackgroundColor;

    return Stack(
      children: [
        child,
        if (overlayState.isVisible) ...[
          // Arrière-plan flou/sombre
          Positioned.fill(
            child: GestureDetector(
              onTap: () => ref.read(reactionOverlayProvider).hideOverlay(),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: Container(
                  color: bgColor,
                ),
              ),
            ),
          ),
          // Overlay des emojis
          if (overlayState.overlayPosition != null)
            Positioned(
              left: overlayState.overlayPosition!.dx,
              top: overlayState.overlayPosition!.dy,
              child: _ReactionPicker(
                message: overlayState.targetMessage!,
                tchat: overlayState.tchat!,
                config: config,
                themeData: themeData,
              ),
            ),
        ],
      ],
    );
  }
}

/// Widget picker d'emojis de réaction
class _ReactionPicker extends HookConsumerWidget {
  final MessageModel message;
  final TchatModel tchat;
  final TchatReactionConfig config;
  final MessageBoxThemeData themeData;

  const _ReactionPicker({
    required this.message,
    required this.tchat,
    required this.config,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final emojiSize = themeData.reactionOverlayEmojiSize ?? 28;
    final overlayPadding = themeData.reactionOverlayPadding ??
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: Container(
        padding: overlayPadding,
        decoration: themeData.reactionOverlayDecoration ??
            config.overlayDecoration ??
            BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: config.availableEmojis.map((emoji) {
            final hasReacted = _hasUserReacted(emoji, userId);
            return _EmojiButton(
              emoji: emoji,
              isSelected: hasReacted,
              emojiSize: emojiSize,
              selectedDecoration: themeData.reactionSelectedDecoration,
              onTap: () => _onEmojiTap(context, ref, emoji, hasReacted),
            );
          }).toList(),
        ),
      ),
    );
  }

  bool _hasUserReacted(String emoji, String userId) {
    final reaction =
        message.reactions.firstWhereOrNull((r) => r.emoji == emoji);
    return reaction?.userIds.contains(userId) ?? false;
  }

  void _onEmojiTap(
      BuildContext context, WidgetRef ref, String emoji, bool isRemoving) {
    if (config.enableHapticFeedback) {
      HapticFeedback.lightImpact();
    }

    final isAdding = !isRemoving;

    // Appeler le callback de sauvegarde ou utiliser le contrôleur par défaut
    if (config.onReactionSaved != null) {
      config.onReactionSaved!.call(
        context,
        ref,
        tchat,
        message,
        emoji,
        isAdding,
      );
    } else {
      // Utiliser le ReactionController par défaut
      ReactionController.toggleReaction(
        context: context,
        ref: ref,
        tchat: tchat,
        message: message,
        emoji: emoji,
        isAdding: isAdding,
      );
    }

    // Fermer l'overlay
    ref.read(reactionOverlayProvider).hideOverlay();
  }
}

/// Bouton emoji individuel avec animation
class _EmojiButton extends StatefulWidget {
  final String emoji;
  final bool isSelected;
  final double emojiSize;
  final BoxDecoration? selectedDecoration;
  final VoidCallback onTap;

  const _EmojiButton({
    required this.emoji,
    required this.isSelected,
    required this.onTap,
    this.emojiSize = 28,
    this.selectedDecoration,
  });

  @override
  State<_EmojiButton> createState() => _EmojiButtonState();
}

class _EmojiButtonState extends State<_EmojiButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: widget.isSelected
                  ? widget.selectedDecoration ??
                      BoxDecoration(
                        color: Theme.of(context)
                            .primaryColor
                            .withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      )
                  : null,
              child: Text(
                widget.emoji,
                style: TextStyle(fontSize: widget.emojiSize),
              ),
            ),
          );
        },
      ),
    );
  }
}
