import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/widgets.dart';
import 'package:wineshare_pro/config/tchat_theme.dart';

AppTheme initTheme(BuildContext context, AppModel model) =>
    buildWsAppTheme()..addTheme(kTchatMessageBoxThemeKey, wsMessageBoxTheme())..addTheme(kTchatMessageThemeKey, wsTchatMessageTheme());
