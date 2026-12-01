// =============================================================================
// 🤖 DOCUMENTATION POUR AGENTS IA - PERMISSION CONFIGURATION
// =============================================================================
//
// PACKAGE: kosmos_permission
// CLÉ DE CONFIGURATION: "kosmos-permission" → PermissionConfig
// CLÉ DE THÈME: "permission_theme" → PermissionThemeData
//
// PAGES: PermissionPage (camera, micro, notifications, location, etc.)
//
// =============================================================================
// CONFIGURATION
// =============================================================================
//
// PermissionConfig
// ├── permissions: List<PermissionType>
// │   → Liste des permissions à demander
// │   → Types: camera, microphone, photos, notifications, location
// │
// └── onAllPermissionsGranted: void Function(BuildContext)?
//     → Callback quand toutes les permissions sont accordées
//
// =============================================================================
// EXEMPLE D'INITIALISATION
// =============================================================================
//
// PermissionConfig initPermissionConfig() {
//   return PermissionConfig(
//     permissions: [
//       PermissionType.camera,
//       PermissionType.microphone,
//       PermissionType.notifications,
//     ],
//     onAllPermissionsGranted: (context) {
//       context.router.replaceAll([const HomeRoute()]);
//     },
//   );
// }
//
// =============================================================================
// NAVIGATION (AutoRouter)
// =============================================================================
//
// // Ouvrir la page de permissions
// context.router.push(const PermissionRoute());
//
// // Après toutes les permissions accordées
// context.router.replaceAll([const HomeRoute()]);
//
// =============================================================================
// THÈME - PermissionThemeData
// =============================================================================
//
// - titleStyle: Style du titre
// - descriptionStyle: Style de la description
// - iconColor: Couleur de l'icône de permission
// - iconSize: Taille de l'icône
// - backgroundColor: Couleur de fond
// - buttonThemeName: Nom du thème de bouton
//
// =============================================================================
// VÉRIFICATION DES PERMISSIONS
// =============================================================================
//
// // Vérifier une permission
// final status = await Permission.camera.status;
// if (status.isGranted) { ... }
//
// // Demander une permission
// final result = await Permission.camera.request();
// if (result.isGranted) { ... }
//
// // Ouvrir les paramètres système
// await openAppSettings();
//
// =============================================================================
