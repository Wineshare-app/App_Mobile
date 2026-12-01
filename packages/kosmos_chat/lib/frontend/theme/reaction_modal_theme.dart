import 'package:core_kosmos/core_kosmos.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:flutter/material.dart';

part 'reaction_modal_theme.freezed.dart';

/// Thème pour le modal des réactions
/// Nom du thème: "reaction_modal"
@freezed
class ReactionModalThemeData with _$ReactionModalThemeData {
  const factory ReactionModalThemeData({
    /// Décoration du container principal du modal
    final BoxDecoration? containerDecoration,

    /// Couleur de fond du modal
    final Color? backgroundColor,

    /// Radius du handle en haut du modal
    final double? handleRadius,

    /// Couleur du handle
    final Color? handleColor,

    /// Largeur du handle
    final double? handleWidth,

    /// Hauteur du handle
    final double? handleHeight,

    /// Style du titre "Réactions"
    final TextStyle? titleStyle,

    /// Couleur de l'indicateur de tab sélectionné
    final Color? tabIndicatorColor,

    /// Couleur du label de tab sélectionné
    final Color? selectedTabLabelColor,

    /// Couleur du label de tab non sélectionné
    final Color? unselectedTabLabelColor,

    /// Taille de l'emoji dans les tabs
    final double? tabEmojiSize,

    /// Style du compteur dans les tabs
    final TextStyle? tabCountStyle,

    /// Décoration du tile utilisateur
    final BoxDecoration? userTileDecoration,

    /// Style du nom d'utilisateur
    final TextStyle? userNameStyle,

    /// Style du nom d'utilisateur supprimé
    final TextStyle? deletedUserNameStyle,

    /// Couleur de fond de l'avatar
    final Color? avatarBackgroundColor,

    /// Couleur de l'icône utilisateur par défaut
    final Color? defaultUserIconColor,

    /// Taille de l'avatar
    final double? avatarSize,
  }) = _ReactionModalThemeData;
}

final ReactionModalThemeData kDefaultReactionModalThemeData =
    ReactionModalThemeData(
  backgroundColor: Colors.white,
  handleColor: Colors.grey[400],
  handleWidth: 40,
  handleHeight: 4,
  handleRadius: 2,
  titleStyle: DefaultAppStyle.darkBlue(18, FontWeight.bold),
  tabIndicatorColor: DefaultColor.darkBlue,
  selectedTabLabelColor: DefaultColor.darkBlue,
  unselectedTabLabelColor: Colors.grey,
  tabEmojiSize: 20,
  tabCountStyle: TextStyle(fontSize: 14),
  userNameStyle: TextStyle(fontWeight: FontWeight.w500),
  deletedUserNameStyle: TextStyle(
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    color: Colors.grey,
  ),
  avatarBackgroundColor: Colors.grey[300],
  defaultUserIconColor: Colors.grey[600],
  avatarSize: 40,
);
