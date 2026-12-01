import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:ui_kosmos_v4/notifBanner/notif_banner.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

enum RestrictedTchatState {
  notSent,
  requester,
  receiver,
  refused,
  receiverAfterRefusal,
}

const Color _kAccentLight = Color(0xFF1B3A6B);
const Color _kAccentDark = Color(0xFF5B8FD4);

Color _accentColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? _kAccentDark
        : _kAccentLight;

void _showBannerAfterPop(
  BuildContext context, {
  required String title,
  required String subTitle,
}) {
  final bannerContext = Navigator.of(context, rootNavigator: true).context;

  context.pop();

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!bannerContext.mounted) return;
    NotifBanner.showToast(
      context: bannerContext,
      fToast: FToast().init(bannerContext),
      backgroundColor: DefaultColor.success,
      title: title,
      subTitle: subTitle,
    );
  });
}

// ---------------------------------------------------------------------------
// Public overlay
// ---------------------------------------------------------------------------

class RestrictedTchatOverlay extends ConsumerWidget {
  final TchatModel tchat;
  final RestrictedTchatState state;

  const RestrictedTchatOverlay({
    super.key,
    required this.tchat,
    required this.state,
  });

  TchatRestrictedStateConfig get _config =>
      getTchatFrontEndConfig().message.restrictedStateConfig;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messageInterface = getTchatBackEndConfig().messageInterface;
    final config = _config;

    Future<void> send() async {
      if (config.onSendRequest != null) {
        await config.onSendRequest!.call(context, ref, tchat);
      } else {
        await messageInterface.sendRestrictedAccessRequest(ref, tchat);
      }
    }

    Future<void> accept() async {
      if (config.onAcceptRequest != null) {
        await config.onAcceptRequest!.call(context, ref, tchat);
      } else {
        await messageInterface.acceptRestrictedAccessRequest(ref, tchat);
      }
    }

    Future<void> refuse() async {
      if (config.onRefuseRequest != null) {
        await config.onRefuseRequest!.call(context, ref, tchat);
      } else {
        await messageInterface.refuseRestrictedAccessRequest(ref, tchat);
        if (context.mounted) {
          _showBannerAfterPop(
            context,
            title:
                "package.tchat.restricted.receiver.refused-banner.title".tr(),
            subTitle:
                "package.tchat.restricted.receiver.refused-banner.subtitle"
                    .tr(),
          );
        }
      }
    }

    Future<void> cancel() async {
      if (config.onCancelRequest != null) {
        await config.onCancelRequest!.call(context, ref, tchat);
      } else {
        await messageInterface.cancelRestrictedAccessRequest(ref, tchat);
        if (context.mounted) {
          _showBannerAfterPop(
            context,
            title: "package.tchat.restricted.requester.cancelled-banner.title"
                .tr(),
            subTitle:
                "package.tchat.restricted.requester.cancelled-banner.subtitle"
                    .tr(),
          );
        }
      }
    }

    Future<void> undoRefuse() async {
      if (config.onUndoRefuse != null) {
        await config.onUndoRefuse!.call(context, ref, tchat);
      } else {
        await messageInterface.undoRefuseRestrictedAccessRequest(ref, tchat);
      }
    }

    final RestrictedTchatBuilderCallback? customBuilder = switch (state) {
      RestrictedTchatState.receiver => config.receiverInfoBuilder,
      RestrictedTchatState.requester => config.requesterInfoBuilder,
      RestrictedTchatState.notSent => config.notSentInfoBuilder,
      RestrictedTchatState.refused => config.refusedInfoBuilder,
      RestrictedTchatState.receiverAfterRefusal =>
        config.receiverAfterRefusalInfoBuilder,
    };

    if (customBuilder != null) {
      final onAccept = state == RestrictedTchatState.receiver ? accept : null;
      return customBuilder(context, ref, tchat, onAccept);
    }

    return _DefaultRestrictedOverlay(
      state: state,
      tchat: tchat,
      onSend: send,
      onAccept: accept,
      onRefuse: refuse,
      onCancel: cancel,
      onUndoRefuse: undoRefuse,
    );
  }
}

// ---------------------------------------------------------------------------
// Default overlay — reads partial builders from config
// ---------------------------------------------------------------------------

class _DefaultRestrictedOverlay extends ConsumerWidget {
  final RestrictedTchatState state;
  final TchatModel tchat;
  final Future<void> Function() onSend;
  final Future<void> Function() onAccept;
  final Future<void> Function() onRefuse;
  final Future<void> Function() onCancel;
  final Future<void> Function() onUndoRefuse;

  const _DefaultRestrictedOverlay({
    required this.state,
    required this.tchat,
    required this.onSend,
    required this.onAccept,
    required this.onRefuse,
    required this.onCancel,
    required this.onUndoRefuse,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = _accentColor(context);
    final config = getTchatFrontEndConfig().message.restrictedStateConfig;

    Widget? resolveTitle(RestrictedTchatPartialBuilderCallback? builder) =>
        builder?.call(context, ref, tchat);
    Widget? resolveSubtitle(RestrictedTchatPartialBuilderCallback? builder) =>
        builder?.call(context, ref, tchat);

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: formatWidth(32)),
      child: switch (state) {
        RestrictedTchatState.receiver => _ReceiverContent(
            accentColor: accent,
            onAccept: onAccept,
            onRefuse: onRefuse,
            titleOverride: resolveTitle(config.receiverTitleBuilder),
            subtitleOverride: resolveSubtitle(config.receiverSubtitleBuilder),
          ),
        RestrictedTchatState.requester => _RequesterContent(
            accentColor: accent,
            onCancel: onCancel,
            titleOverride: resolveTitle(config.requesterTitleBuilder),
            subtitleOverride: resolveSubtitle(config.requesterSubtitleBuilder),
          ),
        RestrictedTchatState.notSent => _NotSentContent(
            accentColor: accent,
            onSend: onSend,
            titleOverride: resolveTitle(config.notSentTitleBuilder),
            subtitleOverride: resolveSubtitle(config.notSentSubtitleBuilder),
          ),
        RestrictedTchatState.refused => _RefusedContent(
            accentColor: accent,
            titleOverride: resolveTitle(config.refusedTitleBuilder),
            subtitleOverride: resolveSubtitle(config.refusedSubtitleBuilder),
          ),
        RestrictedTchatState.receiverAfterRefusal =>
          _ReceiverAfterRefusalContent(
            accentColor: accent,
            onUndoRefuse: onUndoRefuse,
            titleOverride:
                resolveTitle(config.receiverAfterRefusalTitleBuilder),
            subtitleOverride:
                resolveSubtitle(config.receiverAfterRefusalSubtitleBuilder),
          ),
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

TextStyle _titleBase(BuildContext context) => TextStyle(
      fontSize: formatWidth(22),
      fontWeight: FontWeight.bold,
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : const Color(0xFF0F1B2D),
    );

TextStyle _subtitleStyle(BuildContext context) => TextStyle(
      fontSize: formatWidth(13),
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.55)
          : const Color(0xFF0F1B2D).withValues(alpha: 0.5),
    );

Widget _defaultTitle(BuildContext context, String prefix, String accent,
        Color accentColor) =>
    RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: _titleBase(context),
        children: [
          TextSpan(text: prefix),
          TextSpan(
            text: ' $accent',
            style: TextStyle(color: accentColor),
          ),
        ],
      ),
    );

Widget _defaultSubtitle(BuildContext context, String key) => Text(
      key.tr(),
      textAlign: TextAlign.center,
      style: _subtitleStyle(context),
    );

// ---------------------------------------------------------------------------
// notSent
// ---------------------------------------------------------------------------

class _NotSentContent extends StatelessWidget {
  final Color accentColor;
  final Future<void> Function() onSend;
  final Widget? titleOverride;
  final Widget? subtitleOverride;

  const _NotSentContent({
    required this.accentColor,
    required this.onSend,
    this.titleOverride,
    this.subtitleOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        titleOverride ??
            _defaultTitle(
              context,
              "package.tchat.restricted.not-sent.title-prefix".tr(),
              "package.tchat.restricted.not-sent.title-accent".tr(),
              accentColor,
            ),
        sh(formatHeight(16)),
        subtitleOverride ??
            _defaultSubtitle(
                context, "package.tchat.restricted.not-sent.subtitle"),
        sh(formatHeight(32)),
        Button(
          text: "package.tchat.restricted.not-sent.send".tr(),
          onTap: onSend,
          buttonType: ButtonType.primary,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// receiver
// ---------------------------------------------------------------------------

class _ReceiverContent extends StatelessWidget {
  final Color accentColor;
  final Future<void> Function() onAccept;
  final Future<void> Function() onRefuse;
  final Widget? titleOverride;
  final Widget? subtitleOverride;

  const _ReceiverContent({
    required this.accentColor,
    required this.onAccept,
    required this.onRefuse,
    this.titleOverride,
    this.subtitleOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        titleOverride ??
            _defaultTitle(
              context,
              "package.tchat.restricted.receiver.title-prefix".tr(),
              "package.tchat.restricted.receiver.title-accent".tr(),
              accentColor,
            ),
        sh(formatHeight(16)),
        subtitleOverride ??
            _defaultSubtitle(
                context, "package.tchat.restricted.receiver.subtitle"),
        sh(formatHeight(32)),
        Button(
          text: "package.tchat.restricted.receiver.accept".tr(),
          onTap: onAccept,
          buttonType: ButtonType.primary,
        ),
        sh(formatHeight(16)),
        GestureDetector(
          onTap: onRefuse,
          child: Text(
            "package.tchat.restricted.receiver.refuse".tr(),
            style: TextStyle(
              fontSize: formatWidth(14),
              fontWeight: FontWeight.w500,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.65)
                  : const Color(0xFF0F1B2D).withValues(alpha: 0.55),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// requester
// ---------------------------------------------------------------------------

class _RequesterContent extends StatelessWidget {
  final Color accentColor;
  final Future<void> Function() onCancel;
  final Widget? titleOverride;
  final Widget? subtitleOverride;

  const _RequesterContent({
    required this.accentColor,
    required this.onCancel,
    this.titleOverride,
    this.subtitleOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        titleOverride ??
            _defaultTitle(
              context,
              "package.tchat.restricted.requester.title-prefix".tr(),
              "package.tchat.restricted.requester.title-accent".tr(),
              accentColor,
            ),
        sh(formatHeight(16)),
        subtitleOverride ??
            _defaultSubtitle(
                context, "package.tchat.restricted.requester.subtitle"),
        sh(formatHeight(24)),
        GestureDetector(
          onTap: onCancel,
          child: Text(
            "package.tchat.restricted.requester.cancel".tr(),
            style: TextStyle(
              fontSize: formatWidth(14),
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// refused
// ---------------------------------------------------------------------------

class _RefusedContent extends StatelessWidget {
  final Color accentColor;
  final Widget? titleOverride;
  final Widget? subtitleOverride;

  const _RefusedContent({
    required this.accentColor,
    this.titleOverride,
    this.subtitleOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        titleOverride ??
            _defaultTitle(
              context,
              "package.tchat.restricted.refused.title-prefix".tr(),
              "package.tchat.restricted.refused.title-accent".tr(),
              accentColor,
            ),
        sh(formatHeight(16)),
        subtitleOverride ??
            _defaultSubtitle(
                context, "package.tchat.restricted.refused.subtitle"),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// receiverAfterRefusal
// ---------------------------------------------------------------------------

class _ReceiverAfterRefusalContent extends StatelessWidget {
  final Color accentColor;
  final Future<void> Function() onUndoRefuse;
  final Widget? titleOverride;
  final Widget? subtitleOverride;

  const _ReceiverAfterRefusalContent({
    required this.accentColor,
    required this.onUndoRefuse,
    this.titleOverride,
    this.subtitleOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        titleOverride ??
            _defaultTitle(
              context,
              "package.tchat.restricted.receiver-after-refusal.title-prefix"
                  .tr(),
              "package.tchat.restricted.receiver-after-refusal.title-accent"
                  .tr(),
              accentColor,
            ),
        sh(formatHeight(16)),
        subtitleOverride ??
            _defaultSubtitle(context,
                "package.tchat.restricted.receiver-after-refusal.subtitle"),
        sh(formatHeight(32)),
        Button(
          text: "package.tchat.restricted.receiver-after-refusal.undo".tr(),
          onTap: onUndoRefuse,
          buttonType: ButtonType.primary,
        ),
      ],
    );
  }
}
