import 'dart:async';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:kosmos_chat/backend/kosmos_chat_backend.dart';
import 'package:kosmos_chat/frontend/theme/tchat_theme.dart';
import 'package:kosmos_chat/frontend/widget/components/message_builder.dart';

typedef MessageBuilderCallback = Widget Function(
    BuildContext, WidgetRef, MessageModel, TchatModel);
typedef ReplyBuilderCallback = Widget
    Function(BuildContext, WidgetRef, MessageModel, TchatModel, [bool, bool]);
typedef RestrictedTchatBuilderCallback = Widget
    Function(BuildContext, WidgetRef, TchatModel, [FutureOr<void> Function()?]);
typedef RestrictedTchatPartialBuilderCallback = Widget Function(
    BuildContext, WidgetRef, TchatModel);

/// Callback pour la sauvegarde des réactions en base de données
typedef ReactionSaveCallback = Future<void> Function(
    BuildContext context,
    WidgetRef ref,
    TchatModel tchat,
    MessageModel message,
    String emoji,
    bool isAdding);

/// Configuration des réactions pour le chat
class TchatReactionConfig {
  /// Active ou désactive le système de réactions
  /// Si false, les EventListeners ne seront pas attachés
  final bool enableReactions;

  /// Liste des emojis disponibles pour les réactions
  final List<String> availableEmojis;

  /// Durée du LongPress pour déclencher l'overlay (en millisecondes)
  final int longPressDurationMs;

  /// Active ou désactive le Haptic Feedback
  final bool enableHapticFeedback;

  /// Callback pour sauvegarder la réaction en base de données
  final ReactionSaveCallback? onReactionSaved;

  /// Style de l'overlay de réactions
  final BoxDecoration? overlayDecoration;

  /// Style du badge de réaction
  final BoxDecoration? badgeDecoration;

  /// Couleur de l'arrière-plan flou lors de l'ouverture de l'overlay
  final Color overlayBackgroundColor;

  /// Intensité du flou de l'arrière-plan (0 = pas de flou)
  final double backgroundBlurSigma;

  const TchatReactionConfig({
    this.enableReactions = false,
    this.availableEmojis = const ['❤️', '😂', '😮', '😢', '😡', '👍'],
    this.longPressDurationMs = 300,
    this.enableHapticFeedback = true,
    this.onReactionSaved,
    this.overlayDecoration,
    this.badgeDecoration,
    this.overlayBackgroundColor = const Color(0x80000000),
    this.backgroundBlurSigma = 5.0,
  });
}

class TchatFrontEndConfig extends PackageConfig {
  /// Clé canonique pour l'enregistrement dans AppModel.dependencies.packages
  static const String key = "tchat_frontend";

  final TchatListingConfig listing;
  final TchatMessageViewConfig message;
  final bool useDateFormatWithLocal;

  TchatFrontEndConfig({
    this.listing = const TchatListingConfig(),
    this.message = const TchatMessageViewConfig(),
    this.useDateFormatWithLocal = false,
  }) : super(key);
}

/// Récupère la configuration [TchatFrontEndConfig] depuis AppModel.
TchatFrontEndConfig getTchatFrontEndConfig() {
  final config = getAppModel().dependencies.packages[TchatFrontEndConfig.key];
  assert(
    config == null || config is TchatFrontEndConfig,
    'Type mismatch for ${TchatFrontEndConfig.key}',
  );
  return (config as TchatFrontEndConfig?) ?? TchatFrontEndConfig();
}

/// Configuration pour les GIFs
class TchatGifConfig {
  /// Activer/désactiver l'envoi de GIFs
  final bool enableGifs;

  /// Clé API Giphy (obligatoire si enableGifs est true)
  final String? giphyApiKey;

  /// Langue pour les résultats de recherche
  final String language;

  /// Rating des GIFs (g, pg, pg-13, r)
  final String rating;

  const TchatGifConfig({
    this.enableGifs = false,
    this.giphyApiKey,
    this.language = 'fr',
    this.rating = 'g',
  });
}

class TchatRestrictedStateConfig {
  /// Active le système de demande d'accès restreint.
  /// Si false, l'overlay de restriction n'est jamais affiché.
  final bool enableRestrictedAccess;

  /// Builder affiché lorsqu'aucune demande n'a encore été envoyée.
  final RestrictedTchatBuilderCallback? notSentInfoBuilder;

  /// Builder affiché dans la liste des messages lorsque le demandeur
  /// attend l'acceptation de l'autre utilisateur.
  final RestrictedTchatBuilderCallback? requesterInfoBuilder;

  /// Builder affiché dans la liste des messages lorsque le receveur
  /// doit accepter avant de pouvoir répondre.
  final RestrictedTchatBuilderCallback? receiverInfoBuilder;

  /// Builder affiché à la place de la bottom bar lorsque le demandeur
  /// attend l'acceptation.
  final RestrictedTchatBuilderCallback? requesterBottomBuilder;

  /// Builder affiché à la place de la bottom bar lorsque le receveur
  /// doit accepter la demande.
  final RestrictedTchatBuilderCallback? receiverBottomBuilder;

  /// Builder affiché côté demandeur lorsque sa demande a été refusée.
  final RestrictedTchatBuilderCallback? refusedInfoBuilder;

  /// Builder affiché côté receveur après qu'il a refusé (pour annuler le refus).
  final RestrictedTchatBuilderCallback? receiverAfterRefusalInfoBuilder;

  // -- Title builders (remplacent uniquement le titre de l'état) --
  final RestrictedTchatPartialBuilderCallback? notSentTitleBuilder;
  final RestrictedTchatPartialBuilderCallback? receiverTitleBuilder;
  final RestrictedTchatPartialBuilderCallback? requesterTitleBuilder;
  final RestrictedTchatPartialBuilderCallback? refusedTitleBuilder;
  final RestrictedTchatPartialBuilderCallback? receiverAfterRefusalTitleBuilder;

  // -- Subtitle builders (remplacent uniquement le sous-titre de l'état) --
  final RestrictedTchatPartialBuilderCallback? notSentSubtitleBuilder;
  final RestrictedTchatPartialBuilderCallback? receiverSubtitleBuilder;
  final RestrictedTchatPartialBuilderCallback? requesterSubtitleBuilder;
  final RestrictedTchatPartialBuilderCallback? refusedSubtitleBuilder;
  final RestrictedTchatPartialBuilderCallback? receiverAfterRefusalSubtitleBuilder;

  /// Override des actions. Si non fourni, le package utilise
  /// son implémentation Firestore par défaut.
  final Future<void> Function(BuildContext, WidgetRef, TchatModel)? onSendRequest;
  final Future<void> Function(BuildContext, WidgetRef, TchatModel)? onAcceptRequest;
  final Future<void> Function(BuildContext, WidgetRef, TchatModel)? onRefuseRequest;
  final Future<void> Function(BuildContext, WidgetRef, TchatModel)? onCancelRequest;
  final Future<void> Function(BuildContext, WidgetRef, TchatModel)? onUndoRefuse;

  const TchatRestrictedStateConfig({
    this.enableRestrictedAccess = false,
    this.notSentInfoBuilder,
    this.requesterInfoBuilder,
    this.receiverInfoBuilder,
    this.requesterBottomBuilder,
    this.receiverBottomBuilder,
    this.refusedInfoBuilder,
    this.receiverAfterRefusalInfoBuilder,
    this.notSentTitleBuilder,
    this.receiverTitleBuilder,
    this.requesterTitleBuilder,
    this.refusedTitleBuilder,
    this.receiverAfterRefusalTitleBuilder,
    this.notSentSubtitleBuilder,
    this.receiverSubtitleBuilder,
    this.requesterSubtitleBuilder,
    this.refusedSubtitleBuilder,
    this.receiverAfterRefusalSubtitleBuilder,
    this.onSendRequest,
    this.onAcceptRequest,
    this.onRefuseRequest,
    this.onCancelRequest,
    this.onUndoRefuse,
  });
}

class TchatMessageViewConfig {
  final TchatMessageConfig messageConfig;

  /// Configuration des réactions (emojis, LongPress, overlay)
  final TchatReactionConfig reactionConfig;

  /// Configuration des GIFs
  final TchatGifConfig gifConfig;

  /// Configuration des builders liés à un tchat restreint
  /// jusqu'à acceptation.
  final TchatRestrictedStateConfig restrictedStateConfig;

  /// Header (par défaut, affiche le nom du tchat ainsi
  /// que les actions de suppression, appel audio et vidéo
  /// sous réserve de configuration).
  /// Uniquement si [showHeader] est à true.
  final Widget Function(BuildContext, WidgetRef, TchatModel)? headerBuilder;

  /// This configuration will be used on above of the message bar and reply bar.
  final Widget Function(BuildContext, WidgetRef, TchatModel)? bottomBuilder;
  final Widget Function(BuildContext, WidgetRef, TchatModel)? micBuilder;
  final bool showHeader;
  final bool showCallButton;

  final bool showVideoCallButton;
  final bool showTchatAction;
  final bool showTchatPicture;
  final bool canSendMedia;
  final bool Function(TchatModel)? tchatCanSendAudio;
  final bool Function(TchatModel)? tchatCanSendMedia;
  final bool canSendEmoji;

  final bool canSendAudio;
  final String? sendMessageIconPath;
  final FutureVoidCallbackWithContext? onActionPressedEvent;

  const TchatMessageViewConfig({
    this.messageConfig = const TchatMessageConfig(),
    this.reactionConfig = const TchatReactionConfig(),
    this.gifConfig = const TchatGifConfig(),
    this.restrictedStateConfig = const TchatRestrictedStateConfig(),
    this.headerBuilder,
    this.showHeader = true,
    this.showCallButton = false,
    this.showVideoCallButton = false,
    this.micBuilder,
    this.bottomBuilder,
    this.showTchatAction = true,
    this.showTchatPicture = true,
    this.onActionPressedEvent,
    this.canSendAudio = true,
    this.canSendMedia = true,
    this.sendMessageIconPath,
    this.tchatCanSendAudio,
    this.tchatCanSendMedia,
    this.canSendEmoji = true,
  });
}

class TchatMessageConfig {
  final Map<String, MessageBuilderCallback> messageContentBuilders;
  final Map<String, MessageBuilderCallback>? subMessageBuilders;
  final Map<String, MessageBuilderCallback> previewInListBuilders;
  final Map<String, ReplyBuilderCallback> replyToBuilders;
  final Map<String, EdgeInsets>? customTypePadding;
  final List<String> authorizedReplyToUI;
  final List<String>? messageCantBeDeleted;
  final Widget Function(BuildContext, WidgetRef, TchatModel, MessageModel)?
      messageBuilder;
  final void Function(BuildContext, WidgetRef, String? userId)?
      onMessageImageClick;

  const TchatMessageConfig({
    this.subMessageBuilders,
    this.messageCantBeDeleted,
    this.onMessageImageClick,
    this.customTypePadding,
    this.messageContentBuilders = const {
      "text": MessageBuilder.textBuilder,
      "audio": MessageBuilder.audioBuilder,
      "media": MessageBuilder.mediaBuilder,
      "event": MessageBuilder.eventBuilder,
      "gif": MessageBuilder.gifBuilder,
    },
    this.previewInListBuilders = const {
      "text": PreviewBuilder.textPreview,
      "media": PreviewBuilder.mediaPreview,
      "audio": PreviewBuilder.audioPreview,
      "gif": PreviewBuilder.gifPreview,
      "deleted-message": PreviewBuilder.deletedMessageBuilder,
    },
    this.replyToBuilders = const {
      "text": ReplyToBuilder.textReply,
      "media": ReplyToBuilder.mediaReply,
      "audio": ReplyToBuilder.audioReply,
      "gif": ReplyToBuilder.gifReply,
    },
    this.authorizedReplyToUI = const ["text"],
    this.messageBuilder,
  });
}

class TchatListingConfig {
  /// Top action (by default, used to create a new tchat)
  final bool showTopAction;

  final String? topActionSvgAsset;
  final bool showBackButton;
  final bool hideHeaderChatList;
  // add top padding to  chat list Page
  final bool addTopPadding;

  /// Tchat Row (by default, used to display a tchat)
  final Widget Function(BuildContext, TchatModel, TchatThemeData?)?
      tchatRowBuilder;
  final Widget Function(BuildContext)? separatorBuilder;

  final Widget Function(BuildContext, WidgetRef, TchatModel, TchatThemeData?)?
      tchatNameBuilder;
  final Widget Function(BuildContext)? noTchatRowBuilder;
  final ActionPane Function(BuildContext context, TchatModel tchat)?
      buildTchatRowAction;

  final void Function(BuildContext, WidgetRef, TchatModel)?
      onTchatRowListImageClick;

  /// Tchat Action Pane
  final void Function(BuildContext, WidgetRef, TchatModel)? actionMoreEvent;
  final void Function(BuildContext, TchatModel)? actionDeleteEvent;
  final DateTimeAgoIndicatorStyle dateTimeAgoIndicatorStyle;

  const TchatListingConfig({
    this.showTopAction = true,
    this.showBackButton = false,
    this.hideHeaderChatList = false,
    this.addTopPadding = true,
    this.dateTimeAgoIndicatorStyle = DateTimeAgoIndicatorStyle.fixedDate,
    this.topActionSvgAsset,
    this.tchatRowBuilder,
    this.separatorBuilder,
    this.tchatNameBuilder,
    this.noTchatRowBuilder,
    this.buildTchatRowAction,
    this.actionDeleteEvent,
    this.actionMoreEvent,
    this.onTchatRowListImageClick,
  });
}

enum DateTimeAgoIndicatorStyle {
  fixedDate,
  timeSinceLastMessage,
}
