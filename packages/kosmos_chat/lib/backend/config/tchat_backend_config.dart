import 'package:core_kosmos/core_kosmos.dart';
import 'package:kosmos_chat/backend/controller/group_config_controller.dart';
import 'package:kosmos_chat/backend/controller/message_controller.dart';
import 'package:kosmos_chat/backend/kosmos_chat_backend.dart';

/// {@category Config}
/// {@category Tchat}
///
/// Permet de configurer la partie Back-End du package
/// de Kosmos-Tchat.
///
/// Pour configurer celui-ci, utilisez [TchatBackEndConfig.key].
class TchatBackEndConfig extends PackageConfig {
  /// Clé canonique pour l'enregistrement dans AppModel.dependencies.packages
  static const String key = "tchat_backend";

  final TchatInterface tchatInterface;
  final MessageInterface messageInterface;
  final bool showTchatIfNoMessage;
  final bool showTchatIfClosed;
  final GroupConfigInterface groupConfigController;

  TchatBackEndConfig({
    this.tchatInterface = const TchatController(),
    this.messageInterface = const MessageController(),
    this.groupConfigController = const GroupConfigController(),
    this.showTchatIfNoMessage = false,
    this.showTchatIfClosed = false,
  }) : super(key);
}

/// Récupère la configuration [TchatBackEndConfig] depuis AppModel.
TchatBackEndConfig getTchatBackEndConfig() {
  final config = getAppModel().dependencies.packages[TchatBackEndConfig.key];
  assert(
    config == null || config is TchatBackEndConfig,
    'Type mismatch for ${TchatBackEndConfig.key}',
  );
  return (config as TchatBackEndConfig?) ?? TchatBackEndConfig();
}
