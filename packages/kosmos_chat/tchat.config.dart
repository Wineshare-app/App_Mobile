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
// FRONTEND CONFIG
// =============================================================================
//
// TchatFrontEndConfig initTchatFrontEndConfig() {
//   return TchatFrontEndConfig(
//     listing: TchatListingConfig(
//       showTopAction: true,
//       showBackButton: false,
//       dateTimeAgoIndicatorStyle: DateTimeAgoIndicatorStyle.fixedDate,
//     ),
//     messageView: TchatMessageViewConfig(
//       showBackButton: true,
//       showMenuButton: true,
//       showAudioRecordButton: true,
//       showGifButton: true,
//       enableReactionOnMessage: true,
//     ),
//   );
// }
//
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
// BACKEND CONFIG
// =============================================================================
//
// TchatBackEndConfig initTchatBackEndConfig() {
//   return TchatBackEndConfig(
//     showTchatIfNoMessage: true,
//     tchatInterface: const TchatController(),
//     messageInterface: const MessageController(),
//   );
// }
//
// =============================================================================
// EXTENSION DES CONTROLLERS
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
// NAVIGATION (AutoRouter)
// =============================================================================
//
// // Ouvrir la liste des tchats
// context.router.push(const TchatListRoute());
//
// // Ouvrir un tchat spécifique
// context.router.push(TchatMessageRoute(tchatId: tchat.id));
//
// // Ouvrir les paramètres d'un groupe
// context.router.push(TchatGroupSettingsRoute(tchatId: tchat.id));
//
// =============================================================================
