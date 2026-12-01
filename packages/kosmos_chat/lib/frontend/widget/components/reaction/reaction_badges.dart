import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Widget pour afficher les badges de réactions au-dessus d'un message.
/// Affiche le nombre de réactions pour chaque emoji (ex: ❤️ +3, 👍 +4)
class ReactionBadges extends HookConsumerWidget {
  final MessageModel message;
  final bool fromMe;
  final VoidCallback? onTap;
  final MessageBoxThemeData? theme;
  final String? themeName;

  const ReactionBadges({
    super.key,
    required this.message,
    required this.fromMe,
    this.onTap,
    this.theme,
    this.themeName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactions = message.reactions;

    // Filtrer les réactions vides
    final activeReactions =
        reactions.where((r) => r.userIds.isNotEmpty).toList();

    if (activeReactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final MessageBoxThemeData themeData = loadThemeData(
      theme,
      themeName ?? "message_box",
      () => kDefaultMessageBoxThemeData,
      isDark: ref.watch(isDarkModeProvider).isDarkMode,
    );

    return Padding(
      padding: themeData.reactionBadgePadding ??
          EdgeInsets.only(
            bottom: formatHeight(4),
            left: fromMe ? 0 : formatWidth(8),
            right: fromMe ? formatWidth(8) : 0,
          ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment:
            fromMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onTap ?? () => ReactionUsersModal.show(context, message),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: formatWidth(8),
                vertical: formatHeight(4),
              ),
              decoration: themeData.reactionBadgeDecoration ??
                  BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                    border: Border.all(
                      color:
                          Theme.of(context).dividerColor.withValues(alpha: 0.1),
                      width: 0.5,
                    ),
                  ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: _buildReactionChips(activeReactions, themeData),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildReactionChips(
      List<ReactionModel> reactions, MessageBoxThemeData themeData) {
    final List<Widget> chips = [];
    final spacing = themeData.reactionBadgeSpacing ?? 6;
    final emojiSize = themeData.reactionBadgeEmojiSize ?? 14;

    for (int i = 0; i < reactions.length; i++) {
      final reaction = reactions[i];
      final count = reaction.userIds.length;

      if (i > 0) {
        chips.add(SizedBox(width: spacing));
      }

      chips.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              reaction.emoji,
              style: TextStyle(fontSize: emojiSize),
            ),
            if (count > 1) ...[
              SizedBox(width: formatWidth(2)),
              Text(
                count.toString(),
                style: themeData.reactionCountTextStyle ??
                    TextStyle(
                      fontSize: formatWidth(11),
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
              ),
            ],
          ],
        ),
      );
    }

    return chips;
  }
}

/// Widget wrapper qui combine le message avec ses réactions
class MessageWithReactions extends StatelessWidget {
  final Widget messageWidget;
  final MessageModel message;
  final bool fromMe;
  final VoidCallback? onReactionBadgeTap;

  const MessageWithReactions({
    super.key,
    required this.messageWidget,
    required this.message,
    required this.fromMe,
    this.onReactionBadgeTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          fromMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        messageWidget,
        ReactionBadges(
          message: message,
          fromMe: fromMe,
          onTap: onReactionBadgeTap,
        ),
      ],
    );
  }
}
