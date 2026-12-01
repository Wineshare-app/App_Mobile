// =============================================================================
// 🤖 DOCUMENTATION POUR AGENTS IA - SETTINGS CONFIGURATION
// =============================================================================
//
// PACKAGE: kosmos_settings
// CLÉ DE CONFIGURATION: "kosmos-settings" → KosmosSettingsConfig
//
// ⚠️ ATTENTION: La classe déclare super("Kosmos-Settings") mais récupérer
// avec la clé "kosmos-settings" (minuscule).
//
// CLÉS DE THÈME:
//   - "kosmos-settings" → KosmosSettingsThemeData
//   - "settings_cellule" → SettingsCelluleThemeData
//
// PAGES: SettingsPage, SettingsSubPage
//
// =============================================================================
// STRUCTURE DES SETTINGS
// =============================================================================
//
// KosmosSettingsConfig
// └── settingsSection: List<CelluleSection>
//     └── CelluleSection (ex: "Mon Compte")
//         ├── title: String
//         └── cellules: List<CelluleModel>
//             └── CelluleModel
//                 ├── tag: String (identifiant unique)
//                 ├── type: CelluleType (tile, switcher, dropdown)
//                 ├── tileBuilder: Widget Function
//                 ├── subTitleBuilder: Widget Function
//                 ├── prefixBuilder/prefixSvgPath: icône gauche
//                 ├── onTap: action au clic
//                 ├── onSwitch: action pour switcher
//                 └── sectionChild: CelluleSection? (sous-section)
//
// =============================================================================
// TYPES DE CELLULES (CelluleType)
// =============================================================================
//
// - tile: Cellule cliquable standard avec flèche
// - switcher: Cellule avec switch on/off
// - dropdown: Cellule avec menu déroulant
//
// =============================================================================
// EXEMPLE D'INITIALISATION
// =============================================================================
//
// KosmosSettingsConfig initKosmosSettingsConfig() {
//   return KosmosSettingsConfig(
//     settingsSection: (ref) => [
//       CelluleSection(
//         title: (_, __) => "Mon Compte",
//         cellules: [
//           CelluleModel(
//             tag: "profile",
//             tileBuilder: (_, __) => "Mon profil",
//             onTap: (context, __) {
//               context.router.push(const ProfileRoute());
//               return null;
//             },
//           ),
//           CelluleModel(
//             tag: "notifications",
//             type: CelluleType.switcher,
//             tileBuilder: (_, __) => "Notifications",
//             initialSwitchValue: (_, ref) =>
//                 ref.watch(userProvider).metadata?.enablePushNotification ?? false,
//             onSwitch: (ctx, ref, value) async {
//               await NotifController.setPushNotification(ctx, ref, value);
//             },
//           ),
//         ],
//       ),
//     ],
//   );
// }
//
// =============================================================================
// NAVIGATION (AutoRouter)
// =============================================================================
//
// // Ouvrir les paramètres
// context.router.push(const SettingsRoute());
//
// // Naviguer vers une sous-section
// context.router.pushNamed("app/profile/modify/personnal-content");
// context.router.pushNamed("app/profile/security/email");
//
// =============================================================================
// THÈMES
// =============================================================================
//
// KosmosSettingsThemeData:
// - backgroundColor, appBarColor
// - titleStyle, sectionTitleStyle
// - logoutButtonStyle, deleteAccountButtonStyle
//
// SettingsCelluleThemeData:
// - tileStyle, subTitleStyle
// - backgroundColor, borderRadius
// - prefixSize, suffixIcon
// - switchActiveColor, switchInactiveColor
//
// =============================================================================
