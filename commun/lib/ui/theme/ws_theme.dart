import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:package_signalement/package_signalement.dart';
import 'package:permissionrequest/permissons_package.dart';
import 'package:skeleton/skeleton.dart';

import 'ws_color.dart';
import 'ws_dimens.dart';
import 'ws_text.dart';
import 'ws_theme_keys.dart';

final InputDecoration wsInputDecoration = kDefaultInputDecoration.copyWith(
  filled: true,
  fillColor: WsColor.surface,
  hintStyle: WsText.hint,
  errorStyle: WsText.regular(12, color: WsColor.danger),
  contentPadding: EdgeInsets.symmetric(horizontal: formatWidth(18), vertical: formatHeight(16)),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), borderSide: BorderSide.none),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), borderSide: BorderSide(color: WsColor.primary, width: 1)),
  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), borderSide: BorderSide(color: WsColor.danger, width: 1)),
  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), borderSide: BorderSide(color: WsColor.danger, width: 1)),
  disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), borderSide: BorderSide.none),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), borderSide: BorderSide.none),
);

final KosmosButtonThemeData wsPrimaryButtonTheme = KosmosButtonThemeData(
  decoration: BoxDecoration(color: WsColor.primary, borderRadius: BorderRadius.circular(r(WsDimens.radiusButton))),
  height: formatHeight(WsDimens.buttonHeight),
  width: double.infinity,
  buttonTextStyle: WsText.button,
  loaderTheme: const ClassicLoaderThemeData(activeColor: WsColor.white, radius: WsDimens.buttonLoaderRadius),
);

final KosmosButtonThemeData wsSecondaryButtonTheme = KosmosButtonThemeData(
  decoration: BoxDecoration(
    color: WsColor.surface,
    border: Border.all(color: WsColor.border, width: 1),
    borderRadius: BorderRadius.circular(r(WsDimens.radiusButton)),
  ),
  height: formatHeight(WsDimens.buttonHeight),
  width: double.infinity,
  buttonTextStyle: WsText.buttonSecondary,
  loaderTheme: const ClassicLoaderThemeData(activeColor: WsColor.primary, radius: WsDimens.buttonLoaderRadius),
);

final KosmosButtonThemeData wsTextButtonTheme = KosmosButtonThemeData(
  decoration: const BoxDecoration(color: Colors.transparent),
  height: formatHeight(44),
  buttonTextStyle: WsText.link,
  loaderTheme: const ClassicLoaderThemeData(activeColor: WsColor.primary, radius: WsDimens.buttonLoaderRadius),
);

/// Thème complet WineShare (light uniquement). Appelé par `initTheme` du client et du pro.
AppTheme buildWsAppTheme() {
  final appTheme = AppTheme(
    themeData: ThemeData(
      useMaterial3: false,
      scaffoldBackgroundColor: WsColor.background,
      primaryColor: WsColor.primary,
      colorScheme: ColorScheme.light(primary: WsColor.primary, secondary: WsColor.vip, error: WsColor.danger, surface: WsColor.surface),
      fontFamily: WsText.bodyFont,
      // CDC p.5 : « une seule valeur d'animation de transition » pour tout le projet. Le glissement Cupertino (avec la parallaxe de la page
      // dessous et le retour par balayage depuis le bord) sur les deux plateformes : sans cela Android jouait le retour prédictif du système.
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
      splashColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      highlightColor: Colors.transparent,
      datePickerTheme: DatePickerThemeData(backgroundColor: WsColor.surface, headerBackgroundColor: WsColor.primary, headerForegroundColor: WsColor.white),
    ),
  );

  // Boutons
  appTheme.addTheme(UiThemeKeys.buttonPrimary, wsPrimaryButtonTheme);
  appTheme.addTheme(UiThemeKeys.buttonSecondary, wsSecondaryButtonTheme);
  appTheme.addTheme(UiThemeKeys.buttonText, wsTextButtonTheme);
  appTheme.addTheme(WsThemeKeys.backButton, const KosmosButtonThemeData(iconColor: WsColor.text, iconSize: 24));
  appTheme.addTheme(UiThemeKeys.authTiersButton, KosmosButtonThemeData(
    decoration: BoxDecoration(color: WsColor.surface, border: Border.all(color: WsColor.border), borderRadius: BorderRadius.circular(r(WsDimens.radiusField))),
    height: formatHeight(54),
  ));

  // Champs
  appTheme.addTheme(UiThemeKeys.formField, FormFieldThemeData(
    fieldNameStyle: WsText.fieldLabel,
    fieldNameErrorStyle: WsText.medium(13, color: WsColor.danger),
    fieldTextStyle: WsText.body,
    fieldPinStyle: WsText.semiBold(20),
    fieldActionStyle: WsText.link,
    inputDecoration: wsInputDecoration,
    showRequiredIndicator: false, // l'astérisque rouge est rendue par WsFieldLabel
    fieldPinHeight: 52,
    fieldPinWidth: 48,
    fieldPinRadius: 14,
    dropdownColor: WsColor.surface,
  ));

  // Alertes / toasts / bandeau info (p.2, p.33)
  appTheme.addTheme(UiThemeKeys.dialogAlert, AlertTheme(backgroundColor: WsColor.surface, borderRadius: BorderRadius.circular(r(24)), textStyle: WsText.display(20), subtitleStyle: WsText.bodySecondary));
  appTheme.addTheme(UiThemeKeys.toastAlert, AlertTheme(textStyle: WsText.semiBold(15, color: WsColor.white), subtitleStyle: WsText.medium(12.5, color: WsColor.white), borderRadius: BorderRadius.circular(r(12))));
  appTheme.addTheme(WsThemeKeys.alertMessage, AlertTheme(backgroundColor: WsColor.infoLight, borderRadius: BorderRadius.circular(r(WsDimens.radiusField)), textStyle: WsText.regular(13, color: WsColor.info), padding: EdgeInsets.symmetric(horizontal: formatWidth(14), vertical: formatHeight(12))));

  // Switch et slider (filtres, briques suivantes)
  // `WsThemeKeys.switcher` vaut "switch", le nom de thème PAR DÉFAUT de tout KosmosSwicth du package :
  // le surcharger en vert teindrait aussi les switchs de l'app client et des packages Kosmos.
  appTheme.addTheme(WsThemeKeys.switcher, const KosmosSwitchThemeData(padding: 4, trackColor: WsColor.border, activeTrackColor: WsColor.info, thumbColor: WsColor.white));
  // ---- Pro / établissement : le toggle « Établissement visible » (p-094) est VERT, sous un nom dédié.
  appTheme.addTheme(WsThemeKeys.switcherPro, const KosmosSwitchThemeData(padding: 4, trackColor: WsColor.proToggleOff, activeTrackColor: WsColor.proToggleOn, thumbColor: WsColor.white));
  appTheme.addTheme(WsThemeKeys.slider, const CustomSliderThemeData(activeTrackColor: WsColor.primary, inactiveTrackColor: WsColor.border, thumbColor: WsColor.primary, shadowColor: Colors.transparent));
  appTheme.addTheme(WsThemeKeys.loader, const ClassicLoaderThemeData(activeColor: WsColor.primary));

  // Cellules paramètres (p.31) : fond gris clair, icône ronde sombre, chevron
  appTheme.addTheme(UiThemeKeys.settingsCellule, kDefaultCellule.copyWith(
    decoration: BoxDecoration(color: WsColor.surfaceMuted, borderRadius: BorderRadius.circular(r(WsDimens.radiusCard))),
    padding: EdgeInsets.symmetric(horizontal: formatWidth(14), vertical: formatHeight(12)),
    spaceBetweenCellules: formatHeight(8),
    celluleConstraints: BoxConstraints(minHeight: formatHeight(64)),
    titleStyle: WsText.medium(14),
    subtitleStyle: WsText.caption,
    actionIconColor: WsColor.textSecondary,
    prefixIconColor: WsColor.white,
    prefixIconBackgroundColor: WsColor.text,
    switchTheme: const KosmosSwitchThemeData(padding: 4, trackColor: WsColor.border, activeTrackColor: WsColor.info, thumbColor: WsColor.white),
  ));
  appTheme.addTheme(SettingsThemeKeys.main, kDefaultSettingsTheme.copyWith(
    pageBackgroundColor: WsColor.background,
    sectionTitleStyle: WsText.sectionTitle,
    sectionSpacing: formatHeight(20),
    actionIconColor: WsColor.text,
    fullNameStyle: WsText.semiBold(16),
    emailStyle: WsText.bodySecondary,
    subNodeTitleStyle: WsText.subPageTitle,
    subNodeTitleSpacing: formatHeight(28),
    formFieldThemeName: UiThemeKeys.formField,
    settingsButtonThemeName: UiThemeKeys.buttonPrimary,
    dialogBoxNoTextStyle: WsText.buttonSecondary,
  ));

  // Pages auth du skeleton (login, création de compte, OTP, CGVU)
  appTheme.addTheme(SkeletonThemeKeys.authentication, AuthTemplateThemeData(
    titleStyle: WsText.pageTitle,
    popupTitleStyle: WsText.display(20),
    subtitleStyle: WsText.bodySecondary,
    focusableStyle: WsText.link,
    htmlTextStyle: WsText.body,
    linkStyle: WsText.link,
    linkDescriptionStyle: WsText.bodySecondary,
    dividerColor: WsColor.border,
    popupBackgroundColor: WsColor.surface,
    formPadding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
    modalBottomSheetShapeBorder: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.radiusSheet)))),
    authTiersHeight: formatHeight(54),
    authTiersRadius: r(WsDimens.radiusField),
    appBarPreActionWidgetTitleStyle: WsText.bodySecondary,
    appBarActionWidgetTitleStyle: WsText.semiBold(14),
  ));

  // Signalement (p.22-24) et permissions (écrans push / géoloc)
  appTheme.addTheme(SignalementThemeKeys.main, KosmosSignalThemeData(
    titleTextStyle: WsText.pageTitle,
    subTitleTextStyle: WsText.bodySecondary,
    fieldThemeName: UiThemeKeys.formField,
    buttonThemeName: UiThemeKeys.buttonPrimary,
    postButtonStyle: WsText.button,
    backgroundColor: WsColor.background,
    successColor: WsColor.primaryLight,
    iconSuccessColor: WsColor.primary,
  ));
  appTheme.addTheme(PermissionThemeKeys.main, PermissionThemeData(
    titleStyle: WsText.display(22),
    descriptionStyle: WsText.bodySecondary,
    skipButtonStyle: WsText.semiBold(14),
    backgroundColor: WsColor.background,
    backButtonThemeName: WsThemeKeys.backButton,
  ));

  return appTheme;
}
