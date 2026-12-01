// =============================================================================
// 🤖 DOCUMENTATION POUR AGENTS IA - TCHAT CONFIGURATION
// =============================================================================
//
// PACKAGE: kosmos_chat (tchat)
// CLÉS DE CONFIGURATION:
//   - "tchat_frontend" → TchatFrontEndConfig
//   - "tchat_backend"  → TchatBackEndConfig
//   - "tchat_group_settings" → TchatGroupSettingsConfig
//
// CLÉ DE THÈME: "tchat_theme" → TchatThemeData
//
// PAGES: TchatListPage, TchatMessagePage, MediaPreviewerPage, TchatGroupSettingsPage
//
// ROUTES (AutoRouter):
//   AutoRoute(path: "tchat", page: TchatListPage),
//   AutoRoute(path: "tchat/:tchatId", page: TchatMessagePage),
//   AutoRoute(path: "tchat/:tchatId/picker", page: MediaPreviewerPage),
//   AutoRoute(path: "tchat/:tchatId/settings", page: TchatGroupSettingsPage),
//
// =============================================================================

import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/config/tchat_theme.dart';
import 'package:wineshare/controller/ws_message_controller.dart';
import 'package:wineshare/controller/ws_tchat_controller.dart';
import 'package:wineshare/view/widget/sender_ready_audio.dart';

/// Initialise la configuration frontend du tchat.
///
/// Cette fonction configure l'interface utilisateur du tchat:
/// - Options d'affichage de la liste des conversations
/// - Options d'affichage de la vue de message
/// - Builders personnalisés pour les différents types de messages
///
/// 📍 UTILISÉ DANS: main.dart → DependenciesConfig.packages[TchatFrontEndConfig.key]
///
TchatFrontEndConfig initTchatFrontEndConfig({String? giphyApiKey}) {
  return TchatFrontEndConfig(
    listing: const TchatListingConfig(
      showTopAction: true,
      showBackButton: false,
      dateTimeAgoIndicatorStyle: DateTimeAgoIndicatorStyle.fixedDate,
    ),
    message: TchatMessageViewConfig(
      showHeader: true,
      showCallButton: false,
      showVideoCallButton: false,
      canSendAudio: true,
      canSendMedia: true,
      micBuilder: wsMicIcon,
      reactionConfig: const TchatReactionConfig(enableReactions: true),
      // Vocal construit seulement quand son expéditeur est chargé (sinon la bulle du paquet plantait).
      messageConfig: TchatMessageConfig(messageContentBuilders: chatMessageContentBuilders()),
      // gifConfig: TchatGifConfig(
      //   enableGifs: giphyApiKey != null && giphyApiKey.isNotEmpty,
      //   giphyApiKey: giphyApiKey,
      // ),
    ),
  );
}

/// Initialise la configuration backend du tchat.
///
/// Cette fonction configure la logique métier du tchat:
/// - Interfaces de contrôle (tchat, messages)
/// - Options d'affichage des conversations vides
///
/// 📍 UTILISÉ DANS: main.dart → DependenciesConfig.packages[TchatBackEndConfig.key]
///
TchatBackEndConfig initTchatBackEndConfig() {
  return TchatBackEndConfig(
    showTchatIfNoMessage: false,
    showTchatIfClosed: false,
    tchatInterface: WsTchatController(),
    messageInterface: const WsMessageController(),
  );
}

// =============================================================================
// SYSTÈME DE BUILDERS
// =============================================================================
//
// messageContentBuilders: Affichage du message dans la conversation
// previewInListBuilders: Aperçu dans la liste des tchats
// replyToBuilders: Affichage en réponse
//
// Clés: "text", "audio", "media", "event", "gif", + clés personnalisées
//
// =============================================================================
// EXTENSION DES CONTROLLERS (exemple)
// =============================================================================
//
// class CustomTchatController extends TchatController {
//   const CustomTchatController();
//   
//   @override
//   Future<void> openTchat(BuildContext context, WidgetRef ref, TchatModel tchat) async {
//     // Custom logic (analytics, etc.)
//     return super.openTchat(context, ref, tchat);
//   }
// }
//
// class CustomMessageController extends MessageController {
//   const CustomMessageController();
//   
//   @override
//   Future<void> sendMessage(BuildContext context, WidgetRef ref, TchatModel tchat, MessageModel message, {File? file}) async {
//     // Custom logic (moderation, etc.)
//     return super.sendMessage(context, ref, tchat, message, file: file);
//   }
// }
//
// =============================================================================
