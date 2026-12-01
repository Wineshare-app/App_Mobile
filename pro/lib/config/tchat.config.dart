import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/config/tchat_theme.dart';
import 'package:wineshare_pro/controller/pro_message_controller.dart';
import 'package:wineshare_pro/controller/pro_tchat_controller.dart';
import 'package:wineshare_pro/view/widget/sender_ready_audio.dart';

/// Messagerie pro (spec messagerie §3.1). La liste des conversations est maison
/// (`MessagesTabPage`) : seule la vue conversation du package est affichée.
TchatFrontEndConfig initTchatFrontEndConfig() => TchatFrontEndConfig(
      message: TchatMessageViewConfig(
        showHeader: true,
        // Pas d'appel : le pro n'a pas à joindre le numéro personnel d'un client (spec §1.1).
        showCallButton: false,
        showVideoCallButton: false,
        canSendAudio: true,
        canSendMedia: true,
        micBuilder: wsMicIcon,
        reactionConfig: const TchatReactionConfig(enableReactions: true),
        // Vocal construit seulement quand son expéditeur est chargé (sinon la bulle du paquet plantait).
        messageConfig: TchatMessageConfig(messageContentBuilders: chatMessageContentBuilders()),
      ),
    );

/// `showTchatIfNoMessage: false` : un client qui ouvre la conversation sans écrire ne crée pas de
/// ligne vide chez le pro.
TchatBackEndConfig initTchatBackEndConfig() => TchatBackEndConfig(showTchatIfNoMessage: false, showTchatIfClosed: false, tchatInterface: ProTchatController(), messageInterface: const ProMessageController());
