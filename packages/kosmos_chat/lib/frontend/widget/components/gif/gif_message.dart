import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/frontend/widget/components/private/sending_status.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Widget pour afficher un message GIF
class GifMessage extends HookConsumerWidget {
  final MessageModel message;
  final TchatModel tchat;
  final VoidCallback? onTap;
  final double? maxWidth;
  final BorderRadius? borderRadius;

  const GifMessage({
    super.key,
    required this.message,
    required this.tchat,
    this.onTap,
    this.maxWidth,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool fromMe =
        message.senderId == FirebaseAuth.instance.currentUser?.uid;
    final gifUrl = message.content ?? '';

    final MessageBoxThemeData themeData = loadThemeData(
        null, "message_box", () => kDefaultMessageBoxThemeData,
        isDark: ref.watch(isDarkModeProvider).isDarkMode);

    if (gifUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap ?? () => _showFullscreenGif(context, gifUrl),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: maxWidth ?? MediaQuery.of(context).size.width * 0.65,
              maxHeight: 250,
            ),
            child: ClipRRect(
              borderRadius: borderRadius ?? BorderRadius.circular(16),
              child: Image.network(
                gifUrl,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    width: 150,
                    height: 150,
                    color: Colors.grey[300],
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 150,
                  height: 100,
                  color: Colors.grey[300],
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: Colors.grey[600]),
                      const SizedBox(height: 4),
                      Text(
                        'GIF non disponible',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        sh(4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDate(context, themeData, fromMe),
            sw(3),
            if (fromMe)
              buildSendStatus(context, message, tchat, fromMe, themeData),
          ],
        ),
      ],
    );
  }

  Widget _buildDate(
      BuildContext context, MessageBoxThemeData themeData, bool fromMe) {
    final date = message.sendAt ?? DateTime.now();

    final isFrench = Localizations.localeOf(context).languageCode == 'fr';
    final hour = date.hour;
    final minute = date.minute;

    String formattedTime;
    if (isFrench) {
      formattedTime =
          "${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}";
    } else {
      final period = hour >= 12 ? "PM" : "AM";
      final hour12 = hour % 12 == 0 ? 12 : hour % 12;
      formattedTime = "$hour12:${minute.toString().padLeft(2, '0')} $period";
    }

    return Text(formattedTime,
        style: fromMe
            ? themeData.meSendAtTextStyle
            : themeData.otherSendAtTextStyle);
  }

  void _showFullscreenGif(BuildContext context, String gifUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                child: Image.network(
                  gifUrl,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 16,
                right: 16,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
