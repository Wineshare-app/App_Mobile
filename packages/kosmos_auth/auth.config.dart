// =============================================================================
// 🤖 DOCUMENTATION POUR AGENTS IA - AUTH CONFIGURATION
// =============================================================================
//
// PACKAGE: kosmos_auth
// Pas de PackageConfig dédié - utilise AuthThemeData du skeleton
//
// CLÉ DE THÈME: "auth_theme" → AuthThemeData (dans skeleton)
//
// PAGES (dans skeleton):
//   - LoginPage, RegisterPage, ForgotPasswordPage, ResetPasswordPage
//
// =============================================================================
// API PRINCIPALE - AuthController
// =============================================================================
//
// CONNEXION:
// - signInWithEmail(email, password) → Connexion email/password
// - signInWithPhone(verificationId, smsCode) → Connexion après SMS
// - signInWithGoogle() → Connexion Google
// - signInWithApple() → Connexion Apple
//
// INSCRIPTION:
// - signUpWithEmail(email, password, userData) → Création compte email
// - signUpWithPhone(verificationId, smsCode, userData) → Création compte tel
//
// RÉCUPÉRATION:
// - resetPassword(email) → Envoi email de reset
//
// MODIFICATION:
// - updatePassword(oldPassword, newPassword) → Modifier mot de passe
// - updateEmail(newEmail, password) → Modifier email
// - updatePhoneNumber(verificationId, smsCode) → Modifier téléphone
//
// VÉRIFICATION:
// - emailDoesExist(email) → Vérifie si email existe
// - phoneDoesExist(phone) → Vérifie si téléphone existe
//
// SUPPRESSION:
// - deleteAccount() → Suppression du compte
//
// =============================================================================
// NAVIGATION (AutoRouter)
// =============================================================================
//
// // Aller à la page de connexion
// context.router.push(const LoginRoute());
//
// // Aller à la page d'inscription
// context.router.push(const RegisterRoute());
//
// // Aller à la page mot de passe oublié
// context.router.push(const ForgotPasswordRoute());
//
// // Après connexion réussie
// context.router.replaceAll([const HomeRoute()]);
//
// // Déconnexion
// await AuthController.signOut();
// context.router.replaceAll([const LoginRoute()]);
//
// =============================================================================
// GESTION DES ERREURS
// =============================================================================
//
// Les erreurs Firebase sont converties en clés de traduction:
// - "package.kosmos-auth.error-internet" → Pas de connexion
// - "package.kosmos-auth.user-not-found" → Utilisateur non trouvé
// - "package.kosmos-auth.error-default" → Erreur par défaut
//
// =============================================================================
// THÈME - AuthThemeData (skeleton)
// =============================================================================
//
// - backgroundColor: Couleur de fond
// - logoSize: Taille du logo
// - titleStyle: Style du titre
// - subtitleStyle: Style du sous-titre
// - linkStyle: Style des liens
// - fieldThemeName: Nom du thème de champ
// - buttonThemeName: Nom du thème de bouton
// - socialButtonStyle: Style des boutons sociaux
//
// =============================================================================
// FIREBASE AUTH CONFIGURATION
// =============================================================================
//
// Providers à activer dans Firebase Console:
// - Email/Password
// - Phone (SMS)
// - Google Sign-In
// - Apple Sign-In (iOS)
//
// =============================================================================
