// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'message_box.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$MessageBoxThemeData {
  double? get extentRatio => throw _privateConstructorUsedError;
  double? get sendStatusIconSize => throw _privateConstructorUsedError;
  double? get spacingBetweenMessage => throw _privateConstructorUsedError;
  double? get spacingBetweenSameSenderMessage =>
      throw _privateConstructorUsedError;
  double? get messageSenderPPSize => throw _privateConstructorUsedError;
  Color? get replyToIconColor => throw _privateConstructorUsedError;
  Color? get messageErrorColor => throw _privateConstructorUsedError;

  /// Message Box when i was the sender
  BoxDecoration? get meContainerDecoration =>
      throw _privateConstructorUsedError;
  BorderRadiusGeometry? get mePreviousMessageBorderRadius =>
      throw _privateConstructorUsedError;
  TextStyle? get meMessageTextStyle => throw _privateConstructorUsedError;
  TextStyle? get meSendAtTextStyle => throw _privateConstructorUsedError;
  Color? get meMessageSendingColor => throw _privateConstructorUsedError;
  Color? get meMessageSendColor => throw _privateConstructorUsedError;
  Color? get meMessageReadColor => throw _privateConstructorUsedError;
  EdgeInsets? get meMessagePadding => throw _privateConstructorUsedError;
  EdgeInsets? get meMediaMessagePadding => throw _privateConstructorUsedError;
  Color? get meAudioColor => throw _privateConstructorUsedError;
  Color? get meAudioTrackColor => throw _privateConstructorUsedError;
  Color? get meAudioBackTrackColor => throw _privateConstructorUsedError;
  TextStyle? get meAudioTrackTextStyle => throw _privateConstructorUsedError;

  /// Message Box when other user was
  /// the receiver
  BoxDecoration? get otherContainerDecoration =>
      throw _privateConstructorUsedError;
  BorderRadiusGeometry? get otherPreviousMessageBorderRadius =>
      throw _privateConstructorUsedError;
  TextStyle? get otherMessageTextStyle => throw _privateConstructorUsedError;
  TextStyle? get otherSendAtTextStyle => throw _privateConstructorUsedError;
  EdgeInsets? get otherMessagePadding => throw _privateConstructorUsedError;
  EdgeInsets? get otherMediaMessagePadding =>
      throw _privateConstructorUsedError;
  Color? get otherAudioColor => throw _privateConstructorUsedError;
  TextStyle? get otherAudioTrackTextStyle => throw _privateConstructorUsedError;
  Color? get otherAudioReadColor => throw _privateConstructorUsedError;
  Color? get otherAudioFullReadColor => throw _privateConstructorUsedError;
  Color? get otherAudioTrackColor => throw _privateConstructorUsedError;
  Color? get otherAudioBackTrackColor => throw _privateConstructorUsedError;
  TextStyle? get groupSenderTextStyle => throw _privateConstructorUsedError;

  /// Reply to
  BoxDecoration? get otherReplyToDecoration =>
      throw _privateConstructorUsedError;
  BoxDecoration? get meReplyToDecoration => throw _privateConstructorUsedError;
  EdgeInsets? get replyToPadding => throw _privateConstructorUsedError;

  /// ReplyTo Message
  TextStyle? get meReplyMessageUserStyle => throw _privateConstructorUsedError;
  TextStyle? get meReplyMessageContentStyle =>
      throw _privateConstructorUsedError;
  Color? get meReplyMessageToIconColor => throw _privateConstructorUsedError;
  TextStyle? get otherReplyMessageUserStyle =>
      throw _privateConstructorUsedError;
  TextStyle? get otherReplyMessageContentStyle =>
      throw _privateConstructorUsedError;
  Color? get otherReplyMessageToIconColor => throw _privateConstructorUsedError;
  EdgeInsetsGeometry? get replyPadding => throw _privateConstructorUsedError;
  Widget? Function(bool, bool)? get messageAudioControl =>
      throw _privateConstructorUsedError;

  /// Group Color
  List<Color>? get groupNameColors => throw _privateConstructorUsedError;

  /// Reaction Theme
  /// Décoration du badge de réaction sous le message
  BoxDecoration? get reactionBadgeDecoration =>
      throw _privateConstructorUsedError;

  /// Style du texte du compteur de réaction
  TextStyle? get reactionCountTextStyle => throw _privateConstructorUsedError;

  /// Taille de l'emoji dans le badge
  double? get reactionBadgeEmojiSize => throw _privateConstructorUsedError;

  /// Padding du badge de réaction
  EdgeInsets? get reactionBadgePadding => throw _privateConstructorUsedError;

  /// Espacement entre les badges
  double? get reactionBadgeSpacing => throw _privateConstructorUsedError;

  /// Décoration de l'overlay des réactions
  BoxDecoration? get reactionOverlayDecoration =>
      throw _privateConstructorUsedError;

  /// Taille de l'emoji dans l'overlay
  double? get reactionOverlayEmojiSize => throw _privateConstructorUsedError;

  /// Padding de l'overlay
  EdgeInsets? get reactionOverlayPadding => throw _privateConstructorUsedError;

  /// Couleur de fond de l'overlay (avec blur)
  Color? get reactionOverlayBackgroundColor =>
      throw _privateConstructorUsedError;

  /// Intensité du blur de l'overlay
  double? get reactionOverlayBlurSigma => throw _privateConstructorUsedError;

  /// Décoration de l'emoji sélectionné dans l'overlay
  BoxDecoration? get reactionSelectedDecoration =>
      throw _privateConstructorUsedError;

  /// Offset vertical pour l'icône de réponse quand il y a des réactions
  double? get replyIconOffsetWithReactions =>
      throw _privateConstructorUsedError;

  /// Create a copy of MessageBoxThemeData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MessageBoxThemeDataCopyWith<MessageBoxThemeData> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MessageBoxThemeDataCopyWith<$Res> {
  factory $MessageBoxThemeDataCopyWith(
          MessageBoxThemeData value, $Res Function(MessageBoxThemeData) then) =
      _$MessageBoxThemeDataCopyWithImpl<$Res, MessageBoxThemeData>;
  @useResult
  $Res call(
      {double? extentRatio,
      double? sendStatusIconSize,
      double? spacingBetweenMessage,
      double? spacingBetweenSameSenderMessage,
      double? messageSenderPPSize,
      Color? replyToIconColor,
      Color? messageErrorColor,
      BoxDecoration? meContainerDecoration,
      BorderRadiusGeometry? mePreviousMessageBorderRadius,
      TextStyle? meMessageTextStyle,
      TextStyle? meSendAtTextStyle,
      Color? meMessageSendingColor,
      Color? meMessageSendColor,
      Color? meMessageReadColor,
      EdgeInsets? meMessagePadding,
      EdgeInsets? meMediaMessagePadding,
      Color? meAudioColor,
      Color? meAudioTrackColor,
      Color? meAudioBackTrackColor,
      TextStyle? meAudioTrackTextStyle,
      BoxDecoration? otherContainerDecoration,
      BorderRadiusGeometry? otherPreviousMessageBorderRadius,
      TextStyle? otherMessageTextStyle,
      TextStyle? otherSendAtTextStyle,
      EdgeInsets? otherMessagePadding,
      EdgeInsets? otherMediaMessagePadding,
      Color? otherAudioColor,
      TextStyle? otherAudioTrackTextStyle,
      Color? otherAudioReadColor,
      Color? otherAudioFullReadColor,
      Color? otherAudioTrackColor,
      Color? otherAudioBackTrackColor,
      TextStyle? groupSenderTextStyle,
      BoxDecoration? otherReplyToDecoration,
      BoxDecoration? meReplyToDecoration,
      EdgeInsets? replyToPadding,
      TextStyle? meReplyMessageUserStyle,
      TextStyle? meReplyMessageContentStyle,
      Color? meReplyMessageToIconColor,
      TextStyle? otherReplyMessageUserStyle,
      TextStyle? otherReplyMessageContentStyle,
      Color? otherReplyMessageToIconColor,
      EdgeInsetsGeometry? replyPadding,
      Widget? Function(bool, bool)? messageAudioControl,
      List<Color>? groupNameColors,
      BoxDecoration? reactionBadgeDecoration,
      TextStyle? reactionCountTextStyle,
      double? reactionBadgeEmojiSize,
      EdgeInsets? reactionBadgePadding,
      double? reactionBadgeSpacing,
      BoxDecoration? reactionOverlayDecoration,
      double? reactionOverlayEmojiSize,
      EdgeInsets? reactionOverlayPadding,
      Color? reactionOverlayBackgroundColor,
      double? reactionOverlayBlurSigma,
      BoxDecoration? reactionSelectedDecoration,
      double? replyIconOffsetWithReactions});
}

/// @nodoc
class _$MessageBoxThemeDataCopyWithImpl<$Res, $Val extends MessageBoxThemeData>
    implements $MessageBoxThemeDataCopyWith<$Res> {
  _$MessageBoxThemeDataCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MessageBoxThemeData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? extentRatio = freezed,
    Object? sendStatusIconSize = freezed,
    Object? spacingBetweenMessage = freezed,
    Object? spacingBetweenSameSenderMessage = freezed,
    Object? messageSenderPPSize = freezed,
    Object? replyToIconColor = freezed,
    Object? messageErrorColor = freezed,
    Object? meContainerDecoration = freezed,
    Object? mePreviousMessageBorderRadius = freezed,
    Object? meMessageTextStyle = freezed,
    Object? meSendAtTextStyle = freezed,
    Object? meMessageSendingColor = freezed,
    Object? meMessageSendColor = freezed,
    Object? meMessageReadColor = freezed,
    Object? meMessagePadding = freezed,
    Object? meMediaMessagePadding = freezed,
    Object? meAudioColor = freezed,
    Object? meAudioTrackColor = freezed,
    Object? meAudioBackTrackColor = freezed,
    Object? meAudioTrackTextStyle = freezed,
    Object? otherContainerDecoration = freezed,
    Object? otherPreviousMessageBorderRadius = freezed,
    Object? otherMessageTextStyle = freezed,
    Object? otherSendAtTextStyle = freezed,
    Object? otherMessagePadding = freezed,
    Object? otherMediaMessagePadding = freezed,
    Object? otherAudioColor = freezed,
    Object? otherAudioTrackTextStyle = freezed,
    Object? otherAudioReadColor = freezed,
    Object? otherAudioFullReadColor = freezed,
    Object? otherAudioTrackColor = freezed,
    Object? otherAudioBackTrackColor = freezed,
    Object? groupSenderTextStyle = freezed,
    Object? otherReplyToDecoration = freezed,
    Object? meReplyToDecoration = freezed,
    Object? replyToPadding = freezed,
    Object? meReplyMessageUserStyle = freezed,
    Object? meReplyMessageContentStyle = freezed,
    Object? meReplyMessageToIconColor = freezed,
    Object? otherReplyMessageUserStyle = freezed,
    Object? otherReplyMessageContentStyle = freezed,
    Object? otherReplyMessageToIconColor = freezed,
    Object? replyPadding = freezed,
    Object? messageAudioControl = freezed,
    Object? groupNameColors = freezed,
    Object? reactionBadgeDecoration = freezed,
    Object? reactionCountTextStyle = freezed,
    Object? reactionBadgeEmojiSize = freezed,
    Object? reactionBadgePadding = freezed,
    Object? reactionBadgeSpacing = freezed,
    Object? reactionOverlayDecoration = freezed,
    Object? reactionOverlayEmojiSize = freezed,
    Object? reactionOverlayPadding = freezed,
    Object? reactionOverlayBackgroundColor = freezed,
    Object? reactionOverlayBlurSigma = freezed,
    Object? reactionSelectedDecoration = freezed,
    Object? replyIconOffsetWithReactions = freezed,
  }) {
    return _then(_value.copyWith(
      extentRatio: freezed == extentRatio
          ? _value.extentRatio
          : extentRatio // ignore: cast_nullable_to_non_nullable
              as double?,
      sendStatusIconSize: freezed == sendStatusIconSize
          ? _value.sendStatusIconSize
          : sendStatusIconSize // ignore: cast_nullable_to_non_nullable
              as double?,
      spacingBetweenMessage: freezed == spacingBetweenMessage
          ? _value.spacingBetweenMessage
          : spacingBetweenMessage // ignore: cast_nullable_to_non_nullable
              as double?,
      spacingBetweenSameSenderMessage: freezed ==
              spacingBetweenSameSenderMessage
          ? _value.spacingBetweenSameSenderMessage
          : spacingBetweenSameSenderMessage // ignore: cast_nullable_to_non_nullable
              as double?,
      messageSenderPPSize: freezed == messageSenderPPSize
          ? _value.messageSenderPPSize
          : messageSenderPPSize // ignore: cast_nullable_to_non_nullable
              as double?,
      replyToIconColor: freezed == replyToIconColor
          ? _value.replyToIconColor
          : replyToIconColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      messageErrorColor: freezed == messageErrorColor
          ? _value.messageErrorColor
          : messageErrorColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meContainerDecoration: freezed == meContainerDecoration
          ? _value.meContainerDecoration
          : meContainerDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      mePreviousMessageBorderRadius: freezed == mePreviousMessageBorderRadius
          ? _value.mePreviousMessageBorderRadius
          : mePreviousMessageBorderRadius // ignore: cast_nullable_to_non_nullable
              as BorderRadiusGeometry?,
      meMessageTextStyle: freezed == meMessageTextStyle
          ? _value.meMessageTextStyle
          : meMessageTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meSendAtTextStyle: freezed == meSendAtTextStyle
          ? _value.meSendAtTextStyle
          : meSendAtTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meMessageSendingColor: freezed == meMessageSendingColor
          ? _value.meMessageSendingColor
          : meMessageSendingColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meMessageSendColor: freezed == meMessageSendColor
          ? _value.meMessageSendColor
          : meMessageSendColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meMessageReadColor: freezed == meMessageReadColor
          ? _value.meMessageReadColor
          : meMessageReadColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meMessagePadding: freezed == meMessagePadding
          ? _value.meMessagePadding
          : meMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      meMediaMessagePadding: freezed == meMediaMessagePadding
          ? _value.meMediaMessagePadding
          : meMediaMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      meAudioColor: freezed == meAudioColor
          ? _value.meAudioColor
          : meAudioColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meAudioTrackColor: freezed == meAudioTrackColor
          ? _value.meAudioTrackColor
          : meAudioTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meAudioBackTrackColor: freezed == meAudioBackTrackColor
          ? _value.meAudioBackTrackColor
          : meAudioBackTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meAudioTrackTextStyle: freezed == meAudioTrackTextStyle
          ? _value.meAudioTrackTextStyle
          : meAudioTrackTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherContainerDecoration: freezed == otherContainerDecoration
          ? _value.otherContainerDecoration
          : otherContainerDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      otherPreviousMessageBorderRadius: freezed ==
              otherPreviousMessageBorderRadius
          ? _value.otherPreviousMessageBorderRadius
          : otherPreviousMessageBorderRadius // ignore: cast_nullable_to_non_nullable
              as BorderRadiusGeometry?,
      otherMessageTextStyle: freezed == otherMessageTextStyle
          ? _value.otherMessageTextStyle
          : otherMessageTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherSendAtTextStyle: freezed == otherSendAtTextStyle
          ? _value.otherSendAtTextStyle
          : otherSendAtTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherMessagePadding: freezed == otherMessagePadding
          ? _value.otherMessagePadding
          : otherMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      otherMediaMessagePadding: freezed == otherMediaMessagePadding
          ? _value.otherMediaMessagePadding
          : otherMediaMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      otherAudioColor: freezed == otherAudioColor
          ? _value.otherAudioColor
          : otherAudioColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioTrackTextStyle: freezed == otherAudioTrackTextStyle
          ? _value.otherAudioTrackTextStyle
          : otherAudioTrackTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherAudioReadColor: freezed == otherAudioReadColor
          ? _value.otherAudioReadColor
          : otherAudioReadColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioFullReadColor: freezed == otherAudioFullReadColor
          ? _value.otherAudioFullReadColor
          : otherAudioFullReadColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioTrackColor: freezed == otherAudioTrackColor
          ? _value.otherAudioTrackColor
          : otherAudioTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioBackTrackColor: freezed == otherAudioBackTrackColor
          ? _value.otherAudioBackTrackColor
          : otherAudioBackTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      groupSenderTextStyle: freezed == groupSenderTextStyle
          ? _value.groupSenderTextStyle
          : groupSenderTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherReplyToDecoration: freezed == otherReplyToDecoration
          ? _value.otherReplyToDecoration
          : otherReplyToDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      meReplyToDecoration: freezed == meReplyToDecoration
          ? _value.meReplyToDecoration
          : meReplyToDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      replyToPadding: freezed == replyToPadding
          ? _value.replyToPadding
          : replyToPadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      meReplyMessageUserStyle: freezed == meReplyMessageUserStyle
          ? _value.meReplyMessageUserStyle
          : meReplyMessageUserStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meReplyMessageContentStyle: freezed == meReplyMessageContentStyle
          ? _value.meReplyMessageContentStyle
          : meReplyMessageContentStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meReplyMessageToIconColor: freezed == meReplyMessageToIconColor
          ? _value.meReplyMessageToIconColor
          : meReplyMessageToIconColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherReplyMessageUserStyle: freezed == otherReplyMessageUserStyle
          ? _value.otherReplyMessageUserStyle
          : otherReplyMessageUserStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherReplyMessageContentStyle: freezed == otherReplyMessageContentStyle
          ? _value.otherReplyMessageContentStyle
          : otherReplyMessageContentStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherReplyMessageToIconColor: freezed == otherReplyMessageToIconColor
          ? _value.otherReplyMessageToIconColor
          : otherReplyMessageToIconColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      replyPadding: freezed == replyPadding
          ? _value.replyPadding
          : replyPadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsetsGeometry?,
      messageAudioControl: freezed == messageAudioControl
          ? _value.messageAudioControl
          : messageAudioControl // ignore: cast_nullable_to_non_nullable
              as Widget? Function(bool, bool)?,
      groupNameColors: freezed == groupNameColors
          ? _value.groupNameColors
          : groupNameColors // ignore: cast_nullable_to_non_nullable
              as List<Color>?,
      reactionBadgeDecoration: freezed == reactionBadgeDecoration
          ? _value.reactionBadgeDecoration
          : reactionBadgeDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      reactionCountTextStyle: freezed == reactionCountTextStyle
          ? _value.reactionCountTextStyle
          : reactionCountTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      reactionBadgeEmojiSize: freezed == reactionBadgeEmojiSize
          ? _value.reactionBadgeEmojiSize
          : reactionBadgeEmojiSize // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionBadgePadding: freezed == reactionBadgePadding
          ? _value.reactionBadgePadding
          : reactionBadgePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      reactionBadgeSpacing: freezed == reactionBadgeSpacing
          ? _value.reactionBadgeSpacing
          : reactionBadgeSpacing // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionOverlayDecoration: freezed == reactionOverlayDecoration
          ? _value.reactionOverlayDecoration
          : reactionOverlayDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      reactionOverlayEmojiSize: freezed == reactionOverlayEmojiSize
          ? _value.reactionOverlayEmojiSize
          : reactionOverlayEmojiSize // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionOverlayPadding: freezed == reactionOverlayPadding
          ? _value.reactionOverlayPadding
          : reactionOverlayPadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      reactionOverlayBackgroundColor: freezed == reactionOverlayBackgroundColor
          ? _value.reactionOverlayBackgroundColor
          : reactionOverlayBackgroundColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      reactionOverlayBlurSigma: freezed == reactionOverlayBlurSigma
          ? _value.reactionOverlayBlurSigma
          : reactionOverlayBlurSigma // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionSelectedDecoration: freezed == reactionSelectedDecoration
          ? _value.reactionSelectedDecoration
          : reactionSelectedDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      replyIconOffsetWithReactions: freezed == replyIconOffsetWithReactions
          ? _value.replyIconOffsetWithReactions
          : replyIconOffsetWithReactions // ignore: cast_nullable_to_non_nullable
              as double?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MessageBoxThemeDataImplCopyWith<$Res>
    implements $MessageBoxThemeDataCopyWith<$Res> {
  factory _$$MessageBoxThemeDataImplCopyWith(_$MessageBoxThemeDataImpl value,
          $Res Function(_$MessageBoxThemeDataImpl) then) =
      __$$MessageBoxThemeDataImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {double? extentRatio,
      double? sendStatusIconSize,
      double? spacingBetweenMessage,
      double? spacingBetweenSameSenderMessage,
      double? messageSenderPPSize,
      Color? replyToIconColor,
      Color? messageErrorColor,
      BoxDecoration? meContainerDecoration,
      BorderRadiusGeometry? mePreviousMessageBorderRadius,
      TextStyle? meMessageTextStyle,
      TextStyle? meSendAtTextStyle,
      Color? meMessageSendingColor,
      Color? meMessageSendColor,
      Color? meMessageReadColor,
      EdgeInsets? meMessagePadding,
      EdgeInsets? meMediaMessagePadding,
      Color? meAudioColor,
      Color? meAudioTrackColor,
      Color? meAudioBackTrackColor,
      TextStyle? meAudioTrackTextStyle,
      BoxDecoration? otherContainerDecoration,
      BorderRadiusGeometry? otherPreviousMessageBorderRadius,
      TextStyle? otherMessageTextStyle,
      TextStyle? otherSendAtTextStyle,
      EdgeInsets? otherMessagePadding,
      EdgeInsets? otherMediaMessagePadding,
      Color? otherAudioColor,
      TextStyle? otherAudioTrackTextStyle,
      Color? otherAudioReadColor,
      Color? otherAudioFullReadColor,
      Color? otherAudioTrackColor,
      Color? otherAudioBackTrackColor,
      TextStyle? groupSenderTextStyle,
      BoxDecoration? otherReplyToDecoration,
      BoxDecoration? meReplyToDecoration,
      EdgeInsets? replyToPadding,
      TextStyle? meReplyMessageUserStyle,
      TextStyle? meReplyMessageContentStyle,
      Color? meReplyMessageToIconColor,
      TextStyle? otherReplyMessageUserStyle,
      TextStyle? otherReplyMessageContentStyle,
      Color? otherReplyMessageToIconColor,
      EdgeInsetsGeometry? replyPadding,
      Widget? Function(bool, bool)? messageAudioControl,
      List<Color>? groupNameColors,
      BoxDecoration? reactionBadgeDecoration,
      TextStyle? reactionCountTextStyle,
      double? reactionBadgeEmojiSize,
      EdgeInsets? reactionBadgePadding,
      double? reactionBadgeSpacing,
      BoxDecoration? reactionOverlayDecoration,
      double? reactionOverlayEmojiSize,
      EdgeInsets? reactionOverlayPadding,
      Color? reactionOverlayBackgroundColor,
      double? reactionOverlayBlurSigma,
      BoxDecoration? reactionSelectedDecoration,
      double? replyIconOffsetWithReactions});
}

/// @nodoc
class __$$MessageBoxThemeDataImplCopyWithImpl<$Res>
    extends _$MessageBoxThemeDataCopyWithImpl<$Res, _$MessageBoxThemeDataImpl>
    implements _$$MessageBoxThemeDataImplCopyWith<$Res> {
  __$$MessageBoxThemeDataImplCopyWithImpl(_$MessageBoxThemeDataImpl _value,
      $Res Function(_$MessageBoxThemeDataImpl) _then)
      : super(_value, _then);

  /// Create a copy of MessageBoxThemeData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? extentRatio = freezed,
    Object? sendStatusIconSize = freezed,
    Object? spacingBetweenMessage = freezed,
    Object? spacingBetweenSameSenderMessage = freezed,
    Object? messageSenderPPSize = freezed,
    Object? replyToIconColor = freezed,
    Object? messageErrorColor = freezed,
    Object? meContainerDecoration = freezed,
    Object? mePreviousMessageBorderRadius = freezed,
    Object? meMessageTextStyle = freezed,
    Object? meSendAtTextStyle = freezed,
    Object? meMessageSendingColor = freezed,
    Object? meMessageSendColor = freezed,
    Object? meMessageReadColor = freezed,
    Object? meMessagePadding = freezed,
    Object? meMediaMessagePadding = freezed,
    Object? meAudioColor = freezed,
    Object? meAudioTrackColor = freezed,
    Object? meAudioBackTrackColor = freezed,
    Object? meAudioTrackTextStyle = freezed,
    Object? otherContainerDecoration = freezed,
    Object? otherPreviousMessageBorderRadius = freezed,
    Object? otherMessageTextStyle = freezed,
    Object? otherSendAtTextStyle = freezed,
    Object? otherMessagePadding = freezed,
    Object? otherMediaMessagePadding = freezed,
    Object? otherAudioColor = freezed,
    Object? otherAudioTrackTextStyle = freezed,
    Object? otherAudioReadColor = freezed,
    Object? otherAudioFullReadColor = freezed,
    Object? otherAudioTrackColor = freezed,
    Object? otherAudioBackTrackColor = freezed,
    Object? groupSenderTextStyle = freezed,
    Object? otherReplyToDecoration = freezed,
    Object? meReplyToDecoration = freezed,
    Object? replyToPadding = freezed,
    Object? meReplyMessageUserStyle = freezed,
    Object? meReplyMessageContentStyle = freezed,
    Object? meReplyMessageToIconColor = freezed,
    Object? otherReplyMessageUserStyle = freezed,
    Object? otherReplyMessageContentStyle = freezed,
    Object? otherReplyMessageToIconColor = freezed,
    Object? replyPadding = freezed,
    Object? messageAudioControl = freezed,
    Object? groupNameColors = freezed,
    Object? reactionBadgeDecoration = freezed,
    Object? reactionCountTextStyle = freezed,
    Object? reactionBadgeEmojiSize = freezed,
    Object? reactionBadgePadding = freezed,
    Object? reactionBadgeSpacing = freezed,
    Object? reactionOverlayDecoration = freezed,
    Object? reactionOverlayEmojiSize = freezed,
    Object? reactionOverlayPadding = freezed,
    Object? reactionOverlayBackgroundColor = freezed,
    Object? reactionOverlayBlurSigma = freezed,
    Object? reactionSelectedDecoration = freezed,
    Object? replyIconOffsetWithReactions = freezed,
  }) {
    return _then(_$MessageBoxThemeDataImpl(
      extentRatio: freezed == extentRatio
          ? _value.extentRatio
          : extentRatio // ignore: cast_nullable_to_non_nullable
              as double?,
      sendStatusIconSize: freezed == sendStatusIconSize
          ? _value.sendStatusIconSize
          : sendStatusIconSize // ignore: cast_nullable_to_non_nullable
              as double?,
      spacingBetweenMessage: freezed == spacingBetweenMessage
          ? _value.spacingBetweenMessage
          : spacingBetweenMessage // ignore: cast_nullable_to_non_nullable
              as double?,
      spacingBetweenSameSenderMessage: freezed ==
              spacingBetweenSameSenderMessage
          ? _value.spacingBetweenSameSenderMessage
          : spacingBetweenSameSenderMessage // ignore: cast_nullable_to_non_nullable
              as double?,
      messageSenderPPSize: freezed == messageSenderPPSize
          ? _value.messageSenderPPSize
          : messageSenderPPSize // ignore: cast_nullable_to_non_nullable
              as double?,
      replyToIconColor: freezed == replyToIconColor
          ? _value.replyToIconColor
          : replyToIconColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      messageErrorColor: freezed == messageErrorColor
          ? _value.messageErrorColor
          : messageErrorColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meContainerDecoration: freezed == meContainerDecoration
          ? _value.meContainerDecoration
          : meContainerDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      mePreviousMessageBorderRadius: freezed == mePreviousMessageBorderRadius
          ? _value.mePreviousMessageBorderRadius
          : mePreviousMessageBorderRadius // ignore: cast_nullable_to_non_nullable
              as BorderRadiusGeometry?,
      meMessageTextStyle: freezed == meMessageTextStyle
          ? _value.meMessageTextStyle
          : meMessageTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meSendAtTextStyle: freezed == meSendAtTextStyle
          ? _value.meSendAtTextStyle
          : meSendAtTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meMessageSendingColor: freezed == meMessageSendingColor
          ? _value.meMessageSendingColor
          : meMessageSendingColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meMessageSendColor: freezed == meMessageSendColor
          ? _value.meMessageSendColor
          : meMessageSendColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meMessageReadColor: freezed == meMessageReadColor
          ? _value.meMessageReadColor
          : meMessageReadColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meMessagePadding: freezed == meMessagePadding
          ? _value.meMessagePadding
          : meMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      meMediaMessagePadding: freezed == meMediaMessagePadding
          ? _value.meMediaMessagePadding
          : meMediaMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      meAudioColor: freezed == meAudioColor
          ? _value.meAudioColor
          : meAudioColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meAudioTrackColor: freezed == meAudioTrackColor
          ? _value.meAudioTrackColor
          : meAudioTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meAudioBackTrackColor: freezed == meAudioBackTrackColor
          ? _value.meAudioBackTrackColor
          : meAudioBackTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      meAudioTrackTextStyle: freezed == meAudioTrackTextStyle
          ? _value.meAudioTrackTextStyle
          : meAudioTrackTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherContainerDecoration: freezed == otherContainerDecoration
          ? _value.otherContainerDecoration
          : otherContainerDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      otherPreviousMessageBorderRadius: freezed ==
              otherPreviousMessageBorderRadius
          ? _value.otherPreviousMessageBorderRadius
          : otherPreviousMessageBorderRadius // ignore: cast_nullable_to_non_nullable
              as BorderRadiusGeometry?,
      otherMessageTextStyle: freezed == otherMessageTextStyle
          ? _value.otherMessageTextStyle
          : otherMessageTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherSendAtTextStyle: freezed == otherSendAtTextStyle
          ? _value.otherSendAtTextStyle
          : otherSendAtTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherMessagePadding: freezed == otherMessagePadding
          ? _value.otherMessagePadding
          : otherMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      otherMediaMessagePadding: freezed == otherMediaMessagePadding
          ? _value.otherMediaMessagePadding
          : otherMediaMessagePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      otherAudioColor: freezed == otherAudioColor
          ? _value.otherAudioColor
          : otherAudioColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioTrackTextStyle: freezed == otherAudioTrackTextStyle
          ? _value.otherAudioTrackTextStyle
          : otherAudioTrackTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherAudioReadColor: freezed == otherAudioReadColor
          ? _value.otherAudioReadColor
          : otherAudioReadColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioFullReadColor: freezed == otherAudioFullReadColor
          ? _value.otherAudioFullReadColor
          : otherAudioFullReadColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioTrackColor: freezed == otherAudioTrackColor
          ? _value.otherAudioTrackColor
          : otherAudioTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherAudioBackTrackColor: freezed == otherAudioBackTrackColor
          ? _value.otherAudioBackTrackColor
          : otherAudioBackTrackColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      groupSenderTextStyle: freezed == groupSenderTextStyle
          ? _value.groupSenderTextStyle
          : groupSenderTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherReplyToDecoration: freezed == otherReplyToDecoration
          ? _value.otherReplyToDecoration
          : otherReplyToDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      meReplyToDecoration: freezed == meReplyToDecoration
          ? _value.meReplyToDecoration
          : meReplyToDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      replyToPadding: freezed == replyToPadding
          ? _value.replyToPadding
          : replyToPadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      meReplyMessageUserStyle: freezed == meReplyMessageUserStyle
          ? _value.meReplyMessageUserStyle
          : meReplyMessageUserStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meReplyMessageContentStyle: freezed == meReplyMessageContentStyle
          ? _value.meReplyMessageContentStyle
          : meReplyMessageContentStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      meReplyMessageToIconColor: freezed == meReplyMessageToIconColor
          ? _value.meReplyMessageToIconColor
          : meReplyMessageToIconColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      otherReplyMessageUserStyle: freezed == otherReplyMessageUserStyle
          ? _value.otherReplyMessageUserStyle
          : otherReplyMessageUserStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherReplyMessageContentStyle: freezed == otherReplyMessageContentStyle
          ? _value.otherReplyMessageContentStyle
          : otherReplyMessageContentStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      otherReplyMessageToIconColor: freezed == otherReplyMessageToIconColor
          ? _value.otherReplyMessageToIconColor
          : otherReplyMessageToIconColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      replyPadding: freezed == replyPadding
          ? _value.replyPadding
          : replyPadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsetsGeometry?,
      messageAudioControl: freezed == messageAudioControl
          ? _value.messageAudioControl
          : messageAudioControl // ignore: cast_nullable_to_non_nullable
              as Widget? Function(bool, bool)?,
      groupNameColors: freezed == groupNameColors
          ? _value._groupNameColors
          : groupNameColors // ignore: cast_nullable_to_non_nullable
              as List<Color>?,
      reactionBadgeDecoration: freezed == reactionBadgeDecoration
          ? _value.reactionBadgeDecoration
          : reactionBadgeDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      reactionCountTextStyle: freezed == reactionCountTextStyle
          ? _value.reactionCountTextStyle
          : reactionCountTextStyle // ignore: cast_nullable_to_non_nullable
              as TextStyle?,
      reactionBadgeEmojiSize: freezed == reactionBadgeEmojiSize
          ? _value.reactionBadgeEmojiSize
          : reactionBadgeEmojiSize // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionBadgePadding: freezed == reactionBadgePadding
          ? _value.reactionBadgePadding
          : reactionBadgePadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      reactionBadgeSpacing: freezed == reactionBadgeSpacing
          ? _value.reactionBadgeSpacing
          : reactionBadgeSpacing // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionOverlayDecoration: freezed == reactionOverlayDecoration
          ? _value.reactionOverlayDecoration
          : reactionOverlayDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      reactionOverlayEmojiSize: freezed == reactionOverlayEmojiSize
          ? _value.reactionOverlayEmojiSize
          : reactionOverlayEmojiSize // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionOverlayPadding: freezed == reactionOverlayPadding
          ? _value.reactionOverlayPadding
          : reactionOverlayPadding // ignore: cast_nullable_to_non_nullable
              as EdgeInsets?,
      reactionOverlayBackgroundColor: freezed == reactionOverlayBackgroundColor
          ? _value.reactionOverlayBackgroundColor
          : reactionOverlayBackgroundColor // ignore: cast_nullable_to_non_nullable
              as Color?,
      reactionOverlayBlurSigma: freezed == reactionOverlayBlurSigma
          ? _value.reactionOverlayBlurSigma
          : reactionOverlayBlurSigma // ignore: cast_nullable_to_non_nullable
              as double?,
      reactionSelectedDecoration: freezed == reactionSelectedDecoration
          ? _value.reactionSelectedDecoration
          : reactionSelectedDecoration // ignore: cast_nullable_to_non_nullable
              as BoxDecoration?,
      replyIconOffsetWithReactions: freezed == replyIconOffsetWithReactions
          ? _value.replyIconOffsetWithReactions
          : replyIconOffsetWithReactions // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// @nodoc

class _$MessageBoxThemeDataImpl implements _MessageBoxThemeData {
  const _$MessageBoxThemeDataImpl(
      {this.extentRatio,
      this.sendStatusIconSize,
      this.spacingBetweenMessage,
      this.spacingBetweenSameSenderMessage,
      this.messageSenderPPSize,
      this.replyToIconColor,
      this.messageErrorColor,
      this.meContainerDecoration,
      this.mePreviousMessageBorderRadius,
      this.meMessageTextStyle,
      this.meSendAtTextStyle,
      this.meMessageSendingColor,
      this.meMessageSendColor,
      this.meMessageReadColor,
      this.meMessagePadding,
      this.meMediaMessagePadding,
      this.meAudioColor,
      this.meAudioTrackColor,
      this.meAudioBackTrackColor,
      this.meAudioTrackTextStyle,
      this.otherContainerDecoration,
      this.otherPreviousMessageBorderRadius,
      this.otherMessageTextStyle,
      this.otherSendAtTextStyle,
      this.otherMessagePadding,
      this.otherMediaMessagePadding,
      this.otherAudioColor,
      this.otherAudioTrackTextStyle,
      this.otherAudioReadColor,
      this.otherAudioFullReadColor,
      this.otherAudioTrackColor,
      this.otherAudioBackTrackColor,
      this.groupSenderTextStyle,
      this.otherReplyToDecoration,
      this.meReplyToDecoration,
      this.replyToPadding,
      this.meReplyMessageUserStyle,
      this.meReplyMessageContentStyle,
      this.meReplyMessageToIconColor,
      this.otherReplyMessageUserStyle,
      this.otherReplyMessageContentStyle,
      this.otherReplyMessageToIconColor,
      this.replyPadding,
      this.messageAudioControl,
      final List<Color>? groupNameColors,
      this.reactionBadgeDecoration,
      this.reactionCountTextStyle,
      this.reactionBadgeEmojiSize,
      this.reactionBadgePadding,
      this.reactionBadgeSpacing,
      this.reactionOverlayDecoration,
      this.reactionOverlayEmojiSize,
      this.reactionOverlayPadding,
      this.reactionOverlayBackgroundColor,
      this.reactionOverlayBlurSigma,
      this.reactionSelectedDecoration,
      this.replyIconOffsetWithReactions})
      : _groupNameColors = groupNameColors;

  @override
  final double? extentRatio;
  @override
  final double? sendStatusIconSize;
  @override
  final double? spacingBetweenMessage;
  @override
  final double? spacingBetweenSameSenderMessage;
  @override
  final double? messageSenderPPSize;
  @override
  final Color? replyToIconColor;
  @override
  final Color? messageErrorColor;

  /// Message Box when i was the sender
  @override
  final BoxDecoration? meContainerDecoration;
  @override
  final BorderRadiusGeometry? mePreviousMessageBorderRadius;
  @override
  final TextStyle? meMessageTextStyle;
  @override
  final TextStyle? meSendAtTextStyle;
  @override
  final Color? meMessageSendingColor;
  @override
  final Color? meMessageSendColor;
  @override
  final Color? meMessageReadColor;
  @override
  final EdgeInsets? meMessagePadding;
  @override
  final EdgeInsets? meMediaMessagePadding;
  @override
  final Color? meAudioColor;
  @override
  final Color? meAudioTrackColor;
  @override
  final Color? meAudioBackTrackColor;
  @override
  final TextStyle? meAudioTrackTextStyle;

  /// Message Box when other user was
  /// the receiver
  @override
  final BoxDecoration? otherContainerDecoration;
  @override
  final BorderRadiusGeometry? otherPreviousMessageBorderRadius;
  @override
  final TextStyle? otherMessageTextStyle;
  @override
  final TextStyle? otherSendAtTextStyle;
  @override
  final EdgeInsets? otherMessagePadding;
  @override
  final EdgeInsets? otherMediaMessagePadding;
  @override
  final Color? otherAudioColor;
  @override
  final TextStyle? otherAudioTrackTextStyle;
  @override
  final Color? otherAudioReadColor;
  @override
  final Color? otherAudioFullReadColor;
  @override
  final Color? otherAudioTrackColor;
  @override
  final Color? otherAudioBackTrackColor;
  @override
  final TextStyle? groupSenderTextStyle;

  /// Reply to
  @override
  final BoxDecoration? otherReplyToDecoration;
  @override
  final BoxDecoration? meReplyToDecoration;
  @override
  final EdgeInsets? replyToPadding;

  /// ReplyTo Message
  @override
  final TextStyle? meReplyMessageUserStyle;
  @override
  final TextStyle? meReplyMessageContentStyle;
  @override
  final Color? meReplyMessageToIconColor;
  @override
  final TextStyle? otherReplyMessageUserStyle;
  @override
  final TextStyle? otherReplyMessageContentStyle;
  @override
  final Color? otherReplyMessageToIconColor;
  @override
  final EdgeInsetsGeometry? replyPadding;
  @override
  final Widget? Function(bool, bool)? messageAudioControl;

  /// Group Color
  final List<Color>? _groupNameColors;

  /// Group Color
  @override
  List<Color>? get groupNameColors {
    final value = _groupNameColors;
    if (value == null) return null;
    if (_groupNameColors is EqualUnmodifiableListView) return _groupNameColors;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Reaction Theme
  /// Décoration du badge de réaction sous le message
  @override
  final BoxDecoration? reactionBadgeDecoration;

  /// Style du texte du compteur de réaction
  @override
  final TextStyle? reactionCountTextStyle;

  /// Taille de l'emoji dans le badge
  @override
  final double? reactionBadgeEmojiSize;

  /// Padding du badge de réaction
  @override
  final EdgeInsets? reactionBadgePadding;

  /// Espacement entre les badges
  @override
  final double? reactionBadgeSpacing;

  /// Décoration de l'overlay des réactions
  @override
  final BoxDecoration? reactionOverlayDecoration;

  /// Taille de l'emoji dans l'overlay
  @override
  final double? reactionOverlayEmojiSize;

  /// Padding de l'overlay
  @override
  final EdgeInsets? reactionOverlayPadding;

  /// Couleur de fond de l'overlay (avec blur)
  @override
  final Color? reactionOverlayBackgroundColor;

  /// Intensité du blur de l'overlay
  @override
  final double? reactionOverlayBlurSigma;

  /// Décoration de l'emoji sélectionné dans l'overlay
  @override
  final BoxDecoration? reactionSelectedDecoration;

  /// Offset vertical pour l'icône de réponse quand il y a des réactions
  @override
  final double? replyIconOffsetWithReactions;

  @override
  String toString() {
    return 'MessageBoxThemeData(extentRatio: $extentRatio, sendStatusIconSize: $sendStatusIconSize, spacingBetweenMessage: $spacingBetweenMessage, spacingBetweenSameSenderMessage: $spacingBetweenSameSenderMessage, messageSenderPPSize: $messageSenderPPSize, replyToIconColor: $replyToIconColor, messageErrorColor: $messageErrorColor, meContainerDecoration: $meContainerDecoration, mePreviousMessageBorderRadius: $mePreviousMessageBorderRadius, meMessageTextStyle: $meMessageTextStyle, meSendAtTextStyle: $meSendAtTextStyle, meMessageSendingColor: $meMessageSendingColor, meMessageSendColor: $meMessageSendColor, meMessageReadColor: $meMessageReadColor, meMessagePadding: $meMessagePadding, meMediaMessagePadding: $meMediaMessagePadding, meAudioColor: $meAudioColor, meAudioTrackColor: $meAudioTrackColor, meAudioBackTrackColor: $meAudioBackTrackColor, meAudioTrackTextStyle: $meAudioTrackTextStyle, otherContainerDecoration: $otherContainerDecoration, otherPreviousMessageBorderRadius: $otherPreviousMessageBorderRadius, otherMessageTextStyle: $otherMessageTextStyle, otherSendAtTextStyle: $otherSendAtTextStyle, otherMessagePadding: $otherMessagePadding, otherMediaMessagePadding: $otherMediaMessagePadding, otherAudioColor: $otherAudioColor, otherAudioTrackTextStyle: $otherAudioTrackTextStyle, otherAudioReadColor: $otherAudioReadColor, otherAudioFullReadColor: $otherAudioFullReadColor, otherAudioTrackColor: $otherAudioTrackColor, otherAudioBackTrackColor: $otherAudioBackTrackColor, groupSenderTextStyle: $groupSenderTextStyle, otherReplyToDecoration: $otherReplyToDecoration, meReplyToDecoration: $meReplyToDecoration, replyToPadding: $replyToPadding, meReplyMessageUserStyle: $meReplyMessageUserStyle, meReplyMessageContentStyle: $meReplyMessageContentStyle, meReplyMessageToIconColor: $meReplyMessageToIconColor, otherReplyMessageUserStyle: $otherReplyMessageUserStyle, otherReplyMessageContentStyle: $otherReplyMessageContentStyle, otherReplyMessageToIconColor: $otherReplyMessageToIconColor, replyPadding: $replyPadding, messageAudioControl: $messageAudioControl, groupNameColors: $groupNameColors, reactionBadgeDecoration: $reactionBadgeDecoration, reactionCountTextStyle: $reactionCountTextStyle, reactionBadgeEmojiSize: $reactionBadgeEmojiSize, reactionBadgePadding: $reactionBadgePadding, reactionBadgeSpacing: $reactionBadgeSpacing, reactionOverlayDecoration: $reactionOverlayDecoration, reactionOverlayEmojiSize: $reactionOverlayEmojiSize, reactionOverlayPadding: $reactionOverlayPadding, reactionOverlayBackgroundColor: $reactionOverlayBackgroundColor, reactionOverlayBlurSigma: $reactionOverlayBlurSigma, reactionSelectedDecoration: $reactionSelectedDecoration, replyIconOffsetWithReactions: $replyIconOffsetWithReactions)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MessageBoxThemeDataImpl &&
            (identical(other.extentRatio, extentRatio) ||
                other.extentRatio == extentRatio) &&
            (identical(other.sendStatusIconSize, sendStatusIconSize) ||
                other.sendStatusIconSize == sendStatusIconSize) &&
            (identical(other.spacingBetweenMessage, spacingBetweenMessage) ||
                other.spacingBetweenMessage == spacingBetweenMessage) &&
            (identical(other.spacingBetweenSameSenderMessage, spacingBetweenSameSenderMessage) ||
                other.spacingBetweenSameSenderMessage ==
                    spacingBetweenSameSenderMessage) &&
            (identical(other.messageSenderPPSize, messageSenderPPSize) ||
                other.messageSenderPPSize == messageSenderPPSize) &&
            (identical(other.replyToIconColor, replyToIconColor) ||
                other.replyToIconColor == replyToIconColor) &&
            (identical(other.messageErrorColor, messageErrorColor) ||
                other.messageErrorColor == messageErrorColor) &&
            (identical(other.meContainerDecoration, meContainerDecoration) ||
                other.meContainerDecoration == meContainerDecoration) &&
            (identical(other.mePreviousMessageBorderRadius, mePreviousMessageBorderRadius) ||
                other.mePreviousMessageBorderRadius ==
                    mePreviousMessageBorderRadius) &&
            (identical(other.meMessageTextStyle, meMessageTextStyle) ||
                other.meMessageTextStyle == meMessageTextStyle) &&
            (identical(other.meSendAtTextStyle, meSendAtTextStyle) ||
                other.meSendAtTextStyle == meSendAtTextStyle) &&
            (identical(other.meMessageSendingColor, meMessageSendingColor) ||
                other.meMessageSendingColor == meMessageSendingColor) &&
            (identical(other.meMessageSendColor, meMessageSendColor) ||
                other.meMessageSendColor == meMessageSendColor) &&
            (identical(other.meMessageReadColor, meMessageReadColor) ||
                other.meMessageReadColor == meMessageReadColor) &&
            (identical(other.meMessagePadding, meMessagePadding) ||
                other.meMessagePadding == meMessagePadding) &&
            (identical(other.meMediaMessagePadding, meMediaMessagePadding) ||
                other.meMediaMessagePadding == meMediaMessagePadding) &&
            (identical(other.meAudioColor, meAudioColor) ||
                other.meAudioColor == meAudioColor) &&
            (identical(other.meAudioTrackColor, meAudioTrackColor) ||
                other.meAudioTrackColor == meAudioTrackColor) &&
            (identical(other.meAudioBackTrackColor, meAudioBackTrackColor) ||
                other.meAudioBackTrackColor == meAudioBackTrackColor) &&
            (identical(other.meAudioTrackTextStyle, meAudioTrackTextStyle) ||
                other.meAudioTrackTextStyle == meAudioTrackTextStyle) &&
            (identical(other.otherContainerDecoration, otherContainerDecoration) ||
                other.otherContainerDecoration == otherContainerDecoration) &&
            (identical(other.otherPreviousMessageBorderRadius, otherPreviousMessageBorderRadius) ||
                other.otherPreviousMessageBorderRadius ==
                    otherPreviousMessageBorderRadius) &&
            (identical(other.otherMessageTextStyle, otherMessageTextStyle) ||
                other.otherMessageTextStyle == otherMessageTextStyle) &&
            (identical(other.otherSendAtTextStyle, otherSendAtTextStyle) ||
                other.otherSendAtTextStyle == otherSendAtTextStyle) &&
            (identical(other.otherMessagePadding, otherMessagePadding) ||
                other.otherMessagePadding == otherMessagePadding) &&
            (identical(other.otherMediaMessagePadding, otherMediaMessagePadding) ||
                other.otherMediaMessagePadding == otherMediaMessagePadding) &&
            (identical(other.otherAudioColor, otherAudioColor) ||
                other.otherAudioColor == otherAudioColor) &&
            (identical(other.otherAudioTrackTextStyle, otherAudioTrackTextStyle) || other.otherAudioTrackTextStyle == otherAudioTrackTextStyle) &&
            (identical(other.otherAudioReadColor, otherAudioReadColor) || other.otherAudioReadColor == otherAudioReadColor) &&
            (identical(other.otherAudioFullReadColor, otherAudioFullReadColor) || other.otherAudioFullReadColor == otherAudioFullReadColor) &&
            (identical(other.otherAudioTrackColor, otherAudioTrackColor) || other.otherAudioTrackColor == otherAudioTrackColor) &&
            (identical(other.otherAudioBackTrackColor, otherAudioBackTrackColor) || other.otherAudioBackTrackColor == otherAudioBackTrackColor) &&
            (identical(other.groupSenderTextStyle, groupSenderTextStyle) || other.groupSenderTextStyle == groupSenderTextStyle) &&
            (identical(other.otherReplyToDecoration, otherReplyToDecoration) || other.otherReplyToDecoration == otherReplyToDecoration) &&
            (identical(other.meReplyToDecoration, meReplyToDecoration) || other.meReplyToDecoration == meReplyToDecoration) &&
            (identical(other.replyToPadding, replyToPadding) || other.replyToPadding == replyToPadding) &&
            (identical(other.meReplyMessageUserStyle, meReplyMessageUserStyle) || other.meReplyMessageUserStyle == meReplyMessageUserStyle) &&
            (identical(other.meReplyMessageContentStyle, meReplyMessageContentStyle) || other.meReplyMessageContentStyle == meReplyMessageContentStyle) &&
            (identical(other.meReplyMessageToIconColor, meReplyMessageToIconColor) || other.meReplyMessageToIconColor == meReplyMessageToIconColor) &&
            (identical(other.otherReplyMessageUserStyle, otherReplyMessageUserStyle) || other.otherReplyMessageUserStyle == otherReplyMessageUserStyle) &&
            (identical(other.otherReplyMessageContentStyle, otherReplyMessageContentStyle) || other.otherReplyMessageContentStyle == otherReplyMessageContentStyle) &&
            (identical(other.otherReplyMessageToIconColor, otherReplyMessageToIconColor) || other.otherReplyMessageToIconColor == otherReplyMessageToIconColor) &&
            (identical(other.replyPadding, replyPadding) || other.replyPadding == replyPadding) &&
            (identical(other.messageAudioControl, messageAudioControl) || other.messageAudioControl == messageAudioControl) &&
            const DeepCollectionEquality().equals(other._groupNameColors, _groupNameColors) &&
            (identical(other.reactionBadgeDecoration, reactionBadgeDecoration) || other.reactionBadgeDecoration == reactionBadgeDecoration) &&
            (identical(other.reactionCountTextStyle, reactionCountTextStyle) || other.reactionCountTextStyle == reactionCountTextStyle) &&
            (identical(other.reactionBadgeEmojiSize, reactionBadgeEmojiSize) || other.reactionBadgeEmojiSize == reactionBadgeEmojiSize) &&
            (identical(other.reactionBadgePadding, reactionBadgePadding) || other.reactionBadgePadding == reactionBadgePadding) &&
            (identical(other.reactionBadgeSpacing, reactionBadgeSpacing) || other.reactionBadgeSpacing == reactionBadgeSpacing) &&
            (identical(other.reactionOverlayDecoration, reactionOverlayDecoration) || other.reactionOverlayDecoration == reactionOverlayDecoration) &&
            (identical(other.reactionOverlayEmojiSize, reactionOverlayEmojiSize) || other.reactionOverlayEmojiSize == reactionOverlayEmojiSize) &&
            (identical(other.reactionOverlayPadding, reactionOverlayPadding) || other.reactionOverlayPadding == reactionOverlayPadding) &&
            (identical(other.reactionOverlayBackgroundColor, reactionOverlayBackgroundColor) || other.reactionOverlayBackgroundColor == reactionOverlayBackgroundColor) &&
            (identical(other.reactionOverlayBlurSigma, reactionOverlayBlurSigma) || other.reactionOverlayBlurSigma == reactionOverlayBlurSigma) &&
            (identical(other.reactionSelectedDecoration, reactionSelectedDecoration) || other.reactionSelectedDecoration == reactionSelectedDecoration) &&
            (identical(other.replyIconOffsetWithReactions, replyIconOffsetWithReactions) || other.replyIconOffsetWithReactions == replyIconOffsetWithReactions));
  }

  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        extentRatio,
        sendStatusIconSize,
        spacingBetweenMessage,
        spacingBetweenSameSenderMessage,
        messageSenderPPSize,
        replyToIconColor,
        messageErrorColor,
        meContainerDecoration,
        mePreviousMessageBorderRadius,
        meMessageTextStyle,
        meSendAtTextStyle,
        meMessageSendingColor,
        meMessageSendColor,
        meMessageReadColor,
        meMessagePadding,
        meMediaMessagePadding,
        meAudioColor,
        meAudioTrackColor,
        meAudioBackTrackColor,
        meAudioTrackTextStyle,
        otherContainerDecoration,
        otherPreviousMessageBorderRadius,
        otherMessageTextStyle,
        otherSendAtTextStyle,
        otherMessagePadding,
        otherMediaMessagePadding,
        otherAudioColor,
        otherAudioTrackTextStyle,
        otherAudioReadColor,
        otherAudioFullReadColor,
        otherAudioTrackColor,
        otherAudioBackTrackColor,
        groupSenderTextStyle,
        otherReplyToDecoration,
        meReplyToDecoration,
        replyToPadding,
        meReplyMessageUserStyle,
        meReplyMessageContentStyle,
        meReplyMessageToIconColor,
        otherReplyMessageUserStyle,
        otherReplyMessageContentStyle,
        otherReplyMessageToIconColor,
        replyPadding,
        messageAudioControl,
        const DeepCollectionEquality().hash(_groupNameColors),
        reactionBadgeDecoration,
        reactionCountTextStyle,
        reactionBadgeEmojiSize,
        reactionBadgePadding,
        reactionBadgeSpacing,
        reactionOverlayDecoration,
        reactionOverlayEmojiSize,
        reactionOverlayPadding,
        reactionOverlayBackgroundColor,
        reactionOverlayBlurSigma,
        reactionSelectedDecoration,
        replyIconOffsetWithReactions
      ]);

  /// Create a copy of MessageBoxThemeData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MessageBoxThemeDataImplCopyWith<_$MessageBoxThemeDataImpl> get copyWith =>
      __$$MessageBoxThemeDataImplCopyWithImpl<_$MessageBoxThemeDataImpl>(
          this, _$identity);
}

abstract class _MessageBoxThemeData implements MessageBoxThemeData {
  const factory _MessageBoxThemeData(
      {final double? extentRatio,
      final double? sendStatusIconSize,
      final double? spacingBetweenMessage,
      final double? spacingBetweenSameSenderMessage,
      final double? messageSenderPPSize,
      final Color? replyToIconColor,
      final Color? messageErrorColor,
      final BoxDecoration? meContainerDecoration,
      final BorderRadiusGeometry? mePreviousMessageBorderRadius,
      final TextStyle? meMessageTextStyle,
      final TextStyle? meSendAtTextStyle,
      final Color? meMessageSendingColor,
      final Color? meMessageSendColor,
      final Color? meMessageReadColor,
      final EdgeInsets? meMessagePadding,
      final EdgeInsets? meMediaMessagePadding,
      final Color? meAudioColor,
      final Color? meAudioTrackColor,
      final Color? meAudioBackTrackColor,
      final TextStyle? meAudioTrackTextStyle,
      final BoxDecoration? otherContainerDecoration,
      final BorderRadiusGeometry? otherPreviousMessageBorderRadius,
      final TextStyle? otherMessageTextStyle,
      final TextStyle? otherSendAtTextStyle,
      final EdgeInsets? otherMessagePadding,
      final EdgeInsets? otherMediaMessagePadding,
      final Color? otherAudioColor,
      final TextStyle? otherAudioTrackTextStyle,
      final Color? otherAudioReadColor,
      final Color? otherAudioFullReadColor,
      final Color? otherAudioTrackColor,
      final Color? otherAudioBackTrackColor,
      final TextStyle? groupSenderTextStyle,
      final BoxDecoration? otherReplyToDecoration,
      final BoxDecoration? meReplyToDecoration,
      final EdgeInsets? replyToPadding,
      final TextStyle? meReplyMessageUserStyle,
      final TextStyle? meReplyMessageContentStyle,
      final Color? meReplyMessageToIconColor,
      final TextStyle? otherReplyMessageUserStyle,
      final TextStyle? otherReplyMessageContentStyle,
      final Color? otherReplyMessageToIconColor,
      final EdgeInsetsGeometry? replyPadding,
      final Widget? Function(bool, bool)? messageAudioControl,
      final List<Color>? groupNameColors,
      final BoxDecoration? reactionBadgeDecoration,
      final TextStyle? reactionCountTextStyle,
      final double? reactionBadgeEmojiSize,
      final EdgeInsets? reactionBadgePadding,
      final double? reactionBadgeSpacing,
      final BoxDecoration? reactionOverlayDecoration,
      final double? reactionOverlayEmojiSize,
      final EdgeInsets? reactionOverlayPadding,
      final Color? reactionOverlayBackgroundColor,
      final double? reactionOverlayBlurSigma,
      final BoxDecoration? reactionSelectedDecoration,
      final double? replyIconOffsetWithReactions}) = _$MessageBoxThemeDataImpl;

  @override
  double? get extentRatio;
  @override
  double? get sendStatusIconSize;
  @override
  double? get spacingBetweenMessage;
  @override
  double? get spacingBetweenSameSenderMessage;
  @override
  double? get messageSenderPPSize;
  @override
  Color? get replyToIconColor;
  @override
  Color? get messageErrorColor;

  /// Message Box when i was the sender
  @override
  BoxDecoration? get meContainerDecoration;
  @override
  BorderRadiusGeometry? get mePreviousMessageBorderRadius;
  @override
  TextStyle? get meMessageTextStyle;
  @override
  TextStyle? get meSendAtTextStyle;
  @override
  Color? get meMessageSendingColor;
  @override
  Color? get meMessageSendColor;
  @override
  Color? get meMessageReadColor;
  @override
  EdgeInsets? get meMessagePadding;
  @override
  EdgeInsets? get meMediaMessagePadding;
  @override
  Color? get meAudioColor;
  @override
  Color? get meAudioTrackColor;
  @override
  Color? get meAudioBackTrackColor;
  @override
  TextStyle? get meAudioTrackTextStyle;

  /// Message Box when other user was
  /// the receiver
  @override
  BoxDecoration? get otherContainerDecoration;
  @override
  BorderRadiusGeometry? get otherPreviousMessageBorderRadius;
  @override
  TextStyle? get otherMessageTextStyle;
  @override
  TextStyle? get otherSendAtTextStyle;
  @override
  EdgeInsets? get otherMessagePadding;
  @override
  EdgeInsets? get otherMediaMessagePadding;
  @override
  Color? get otherAudioColor;
  @override
  TextStyle? get otherAudioTrackTextStyle;
  @override
  Color? get otherAudioReadColor;
  @override
  Color? get otherAudioFullReadColor;
  @override
  Color? get otherAudioTrackColor;
  @override
  Color? get otherAudioBackTrackColor;
  @override
  TextStyle? get groupSenderTextStyle;

  /// Reply to
  @override
  BoxDecoration? get otherReplyToDecoration;
  @override
  BoxDecoration? get meReplyToDecoration;
  @override
  EdgeInsets? get replyToPadding;

  /// ReplyTo Message
  @override
  TextStyle? get meReplyMessageUserStyle;
  @override
  TextStyle? get meReplyMessageContentStyle;
  @override
  Color? get meReplyMessageToIconColor;
  @override
  TextStyle? get otherReplyMessageUserStyle;
  @override
  TextStyle? get otherReplyMessageContentStyle;
  @override
  Color? get otherReplyMessageToIconColor;
  @override
  EdgeInsetsGeometry? get replyPadding;
  @override
  Widget? Function(bool, bool)? get messageAudioControl;

  /// Group Color
  @override
  List<Color>? get groupNameColors;

  /// Reaction Theme
  /// Décoration du badge de réaction sous le message
  @override
  BoxDecoration? get reactionBadgeDecoration;

  /// Style du texte du compteur de réaction
  @override
  TextStyle? get reactionCountTextStyle;

  /// Taille de l'emoji dans le badge
  @override
  double? get reactionBadgeEmojiSize;

  /// Padding du badge de réaction
  @override
  EdgeInsets? get reactionBadgePadding;

  /// Espacement entre les badges
  @override
  double? get reactionBadgeSpacing;

  /// Décoration de l'overlay des réactions
  @override
  BoxDecoration? get reactionOverlayDecoration;

  /// Taille de l'emoji dans l'overlay
  @override
  double? get reactionOverlayEmojiSize;

  /// Padding de l'overlay
  @override
  EdgeInsets? get reactionOverlayPadding;

  /// Couleur de fond de l'overlay (avec blur)
  @override
  Color? get reactionOverlayBackgroundColor;

  /// Intensité du blur de l'overlay
  @override
  double? get reactionOverlayBlurSigma;

  /// Décoration de l'emoji sélectionné dans l'overlay
  @override
  BoxDecoration? get reactionSelectedDecoration;

  /// Offset vertical pour l'icône de réponse quand il y a des réactions
  @override
  double? get replyIconOffsetWithReactions;

  /// Create a copy of MessageBoxThemeData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MessageBoxThemeDataImplCopyWith<_$MessageBoxThemeDataImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
