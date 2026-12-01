import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:skeleton/skeleton.dart';

/// Titre de la page d'inscription : celui du paquet Skeleton à l'identique (texte, style, alignement),
/// puis l'information sur l'adresse e-mail, réservée au compte professionnel.
class RegisterTitle extends ConsumerWidget {
  const RegisterTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeData = loadThemeData<AuthTemplateThemeData>(
      null,
      'authentication_theme',
      () => const AuthTemplateThemeData(),
      isDark: ref.watch(isDarkModeProvider).isDarkMode,
    );
    return Padding(
      padding: themeData.titlePadding ?? EdgeInsets.symmetric(horizontal: formatWidth(29)),
      // stretch : le bloc prend toute la largeur, le titre reste centré comme celui du paquet.
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
          'package.skeleton.auth.create-account-title'.tr(),
          textAlign: TextAlign.center,
          style: themeData.titleStyle ?? DefaultAppStyle.darkBlue(23),
        ),
        sh(12),
        Text('app.auth.register-email-notice'.tr(), textAlign: TextAlign.center, style: WsText.bodySecondary),
      ]),
    );
  }
}
