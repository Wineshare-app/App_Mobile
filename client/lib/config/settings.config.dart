import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:skeleton/skeleton.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wineshare/util/account_actions.dart';
import 'package:wineshare/view/widget/invite_card.dart';

// =============================================================================
// SIGN-IN TYPE DETECTION
// =============================================================================

enum SignInType {
  emailPassword,
  google,
  apple,
  facebook,
  anonymous,
  none,
  unknown,
}

SignInType getCurrentUserSignInType() {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    return SignInType.none;
  }

  if (user.isAnonymous) {
    return SignInType.anonymous;
  }

  final providers = user.providerData.map((p) => p.providerId).toList();

  if (providers.contains('password')) {
    return SignInType.emailPassword;
  }
  if (providers.contains('google.com')) {
    return SignInType.google;
  }
  if (providers.contains('apple.com')) {
    return SignInType.apple;
  }
  if (providers.contains('facebook.com')) {
    return SignInType.facebook;
  }

  return SignInType.unknown;
}

bool isSocialLogin() {
  final type = getCurrentUserSignInType();
  return type == SignInType.google ||
      type == SignInType.apple ||
      type == SignInType.facebook;
}

// =============================================================================
// PARAMÈTRES WINESHARE (p.31)
// =============================================================================

typedef _CellTap = FutureOr<bool?> Function(BuildContext, WidgetRef);

const _darkCircle = BoxDecoration(color: WsColor.text, shape: BoxShape.circle);

Widget _whiteIcon(IconData icon) => Icon(icon, color: WsColor.white, size: 18);

/// Icône contour verte sans pastille (sous-page Sécurité p.33).
Widget _greenIcon(IconData icon) => Icon(icon, color: WsColor.primary, size: 22);

SettingsCelluleThemeData _cellTheme() => loadThemeData(null, UiThemeKeys.settingsCellule, () => kDefaultCellule);

/// Cellule p.31 : [icon] = icône blanche sur pastille sombre ; [prefix] = widget libre (svg réseau social, icône verte).
CelluleModel _cell({
  required String tag,
  required String title,
  IconData? icon,
  Widget? prefix,
  String Function(BuildContext, WidgetRef)? subtitle,
  CelluleType type = CelluleType.action,
  _CellTap? onTap,
  FutureOr<bool> Function(BuildContext, WidgetRef, bool)? onSwitch,
  bool Function(BuildContext, WidgetRef)? initialSwitchValue,
  CelluleSection? sectionChild,
}) =>
    CelluleModel(
      tag: tag,
      type: type,
      tileBuilder: (_, _) => title,
      subTitleBuilder: subtitle,
      prefixBuilder: icon != null
          ? (_, _) => _whiteIcon(icon)
          : prefix != null
              ? (_, _) => prefix
              : null,
      prefixBuilderParentDecoration: icon != null ? _darkCircle : null,
      onTap: onTap,
      onSwitch: onSwitch,
      initialSwitchValue: initialSwitchValue,
      sectionChild: sectionChild,
    );

/// Navigation relative au router courant (profil) ; les chemins racine (legal-information/…) remontent tout seuls.
_CellTap _push(String path) => (ctx, _) {
      ctx.router.pushNamed(path);
      return null;
    };

Future<bool?> _openMetaUrl(String? Function(AppMetadataConfig? meta) pick) async {
  final url = pick(await AppMetadataController.getMetadata());
  if (url != null && url.isNotEmpty) await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  return null;
}

KosmosSettingsConfig initKosmosSettingsConfig() {
  return KosmosSettingsConfig(
    showProfilInfo: false,
    // Déconnexion et suppression ne vivent plus que dans le « ⋯ » du skeleton, qui appelle ce rappel avec le contexte
    // de SettingsPage (élément ConsumerStatefulElement = WidgetRef). On fait tout le flux ici (confirmation p.39,
    // fonction, déconnexion, reset) et `false` évite que le skeleton le refasse.
    areYouSureDeleteAccount: (context) async {
      await AccountActions.deleteAccount(context, context as WidgetRef);
      return false;
    },
    settingsHeaderBuilder: (_, ref) {
      final user = ref.watch(userProvider).user;
      final image = user?.userProfileImage?.compressedUrl ?? user?.userProfileImage?.url;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('app.settings.title'.tr(), style: WsText.pageTitle),
        sh(16),
        SettingsCellule(
          theme: _cellTheme().copyWith(titleStyle: WsText.semiBold(16), subtitleStyle: WsText.bodySecondary),
          model: CelluleModel(
            tag: "profile-card",
            tileBuilder: (_, _) => "${user?.firstname ?? ''} ${user?.lastname ?? ''}".trim(),
            subTitleBuilder: (_, _) => user?.email ?? '',
            prefixBuilderSize: Size(formatWidth(48), formatWidth(48)),
            prefixBuilder: (_, _) => image != null ? CachedNetworkImage(imageUrl: image, fit: BoxFit.cover) : Image.asset("assets/images/img_user_profil.png", fit: BoxFit.cover),
            onTap: _push("my-account"),
          ),
        ),
        sh(20),
      ]);
    },
    settingsSection: (_) => <CelluleSection>[
      CelluleSection(title: (_, _) => 'app.settings.section.security'.tr(), cellules: [
        // Le skeleton remplace cet onTap par la navigation vers settings/account-security (SubNodePage p.33).
        _cell(
          tag: "account-security",
          title: 'app.settings.account-security'.tr(),
          icon: WsGlyphs.shieldSecurity,
          onTap: (_, _) => null,
          sectionChild: CelluleSection(
            title: (_, _) => 'app.settings.section.security'.tr(),
            cellules: [
              if (!isSocialLogin())
                _cell(tag: "security-change-email", title: 'package.settings.node.change-email.title'.tr(), prefix: _greenIcon(WsGlyphs.mail), subtitle: (_, ref) => ref.watch(userProvider).user?.email ?? '', onTap: _push("security/email")),
              if (!isSocialLogin())
                _cell(tag: "security-change-password", title: 'package.settings.node.change-password.title'.tr(), prefix: _greenIcon(WsGlyphs.lock), subtitle: (_, _) => '••••••••', onTap: _push("security/password")),
              _cell(tag: "security-phone-number", title: 'package.settings.node.phone-number.title'.tr(), prefix: _greenIcon(WsGlyphs.call), subtitle: (_, ref) => ref.watch(userProvider).user?.phone ?? '', onTap: _push("security/phone-number")),
            ],
            bottomBuilder: (_, _) => Padding(
              padding: EdgeInsets.symmetric(horizontal: formatWidth(27.5)),
              child: AlertMessage(content: 'app.settings.social-hint'.tr(), type: AlertType.info, themeName: WsThemeKeys.alertMessage),
            ),
          ),
        ),
      ]),
      CelluleSection(title: (_, _) => 'app.settings.section.privacy'.tr(), cellules: [
        _cell(tag: "blocked-users", title: 'package.settings.node.blocked-users.title'.tr(), icon: WsGlyphs.user, onTap: _push("blocked-users")),
      ]),
      CelluleSection(title: (_, _) => 'package.settings.section-title.settings'.tr(), cellules: [
        _cell(
          tag: "settings-push-notif",
          title: 'package.settings.node.push-notif.title'.tr(),
          icon: WsGlyphs.notification,
          type: CelluleType.switcher,
          initialSwitchValue: (_, ref) => ref.watch(userProvider).metadata?.enablePushNotification ?? false,
          onSwitch: (ctx, ref, newVal) async {
            final ok = await NotifPermissionController.setPushNotificationPermission(ctx, ref, newVal, FirebaseAuth.instance.currentUser!.uid);
            // Le paquet renvoie false sans rien dire quand la permission est refusée : on renvoie vers les Réglages (ticket 8).
            if (newVal && !ok && ctx.mounted) {
              final status = await Permission.notification.status;
              if (!ctx.mounted) return ok;
              if (status.isDenied || status.isPermanentlyDenied) {
                await SettingsController.permissionToRedirectToSettings(ctx, 'notification');
              } else {
                EasyLoading.showError('app.settings.push-failed'.tr());
              }
            }
            return ok;
          },
        ),
        _cell(tag: "referral", title: 'app.settings.referral'.tr(), icon: WsGlyphs.crown, onTap: _push("referral")),
      ]),
      CelluleSection(title: (_, _) => 'app.settings.section.support'.tr(), cellules: [
        _cell(tag: "help", title: 'app.settings.help'.tr(), icon: WsGlyphs.messageQuestion, onTap: (_, _) async {
          final email = (await AppMetadataController.getMetadata())?.contactEmail ?? '';
          await launchUrl(Uri.parse("mailto:$email?subject=${Uri.encodeComponent('Aide WineShare')}"));
          return null;
        }),
        _cell(tag: "share", title: 'app.settings.share'.tr(), icon: WsGlyphs.exportArrow, onTap: (ctx, ref) async {
          final code = (ref.read(userProvider).userAppData as UserAppData?)?.referralCode ?? '';
          final message = (await AppMetadataController.getMetadata())?.shareMessage;
          if (ctx.mounted) await showInviteSheet(ctx, code: code, message: message);
          return null;
        }),
      ]),
      CelluleSection(title: (_, _) => 'app.settings.section.legal'.tr(), cellules: [
        _cell(tag: "link-policy", title: 'package.settings.node.link.privacy-policy'.tr(), onTap: _push("legal-information/privacy-policy")),
        _cell(tag: "link-cgvu", title: 'app.settings.cgvu'.tr(), onTap: _push("legal-information/cgvu")),
        _cell(tag: "link-legal", title: 'package.settings.node.link.legal-notice'.tr(), onTap: _push("legal-information/legal-notice")),
      ]),
      CelluleSection(title: (_, _) => 'package.settings.section-title.social'.tr(), cellules: [
        _cell(tag: "social-facebook", title: 'package.settings.node.social.facebook'.tr(), prefix: SvgPicture.asset("assets/svg/fb.svg", fit: BoxFit.cover), onTap: (_, _) => _openMetaUrl((meta) => meta?.facebookUrl)),
        _cell(tag: "social-instagram", title: 'package.settings.node.social.instagram'.tr(), prefix: SvgPicture.asset("assets/svg/insta.svg", fit: BoxFit.cover), onTap: (_, _) => _openMetaUrl((meta) => meta?.instagramUrl)),
        _cell(tag: "social-tiktok", title: 'app.settings.tiktok'.tr(), prefix: SvgPicture.asset("assets/svg/tiktok.svg", fit: BoxFit.cover), onTap: (_, _) => _openMetaUrl((meta) => meta?.tiktokUrl)),
      ]),
    ],
  );
}
