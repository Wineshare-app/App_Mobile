import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:flutter/material.dart';

part 'signalement_theme.freezed.dart';

/// {@category Theme}
/// 
/// Permet de configurer les pages de Signalement / Annulations.
/// 
/// Vous pouvez utiliser le thème par défaut [kKosmosSignalThemeData]
/// ou alors définir votre propre thème.
/// Par défaut, les [SignalPage] utilise la clé "signal_theme"
@freezed
class KosmosSignalThemeData with _$KosmosSignalThemeData {
  const factory KosmosSignalThemeData({
    final TextStyle? titleTextStyle,
    final TextStyle? subTitleTextStyle,
    final String? fieldThemeName,
    final String? buttonThemeName,
    final TextStyle? postButtonStyle,
    final Color? successColor,
    final Color? iconSuccessColor,
    final Color? backgroundColor,
  }) = _KosmosSignalThemeData;
}

final KosmosSignalThemeData kKosmosSignalThemeData = KosmosSignalThemeData(
  titleTextStyle: DefaultAppStyle.darkBlue(24),
  subTitleTextStyle: DefaultAppStyle.darkGrey(13, FontWeight.w400),
  postButtonStyle: DefaultAppStyle.darkGrey(13, FontWeight.w500),
  iconSuccessColor: Colors.white,
);
