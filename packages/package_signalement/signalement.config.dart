// =============================================================================
// 🤖 DOCUMENTATION POUR AGENTS IA - SIGNALEMENT CONFIGURATION
// =============================================================================
//
// PACKAGE: kosmos_signalement
// CLÉ DE THÈME: "signal_theme" → KosmosSignalThemeData
//
// PAGES: SignalPage, ReportUserPage, CancellationPage
//
// =============================================================================
// TYPES DE SIGNALEMENT (SignalementType)
// =============================================================================
//
// - cancellation: Demande d'annulation
// - report: Signalement (contenu inapproprié, utilisateur)
// - other: Autre type
//
// =============================================================================
// THÈME - KosmosSignalThemeData
// =============================================================================
//
// - titleTextStyle: Style du titre
// - subTitleTextStyle: Style du sous-titre
// - fieldThemeName: Nom du thème de champ
// - buttonThemeName: Nom du thème de bouton
// - postButtonStyle: Style du bouton d'envoi
// - successColor: Couleur de confirmation
// - iconSuccessColor: Couleur de l'icône
// - backgroundColor: Couleur de fond
//
// =============================================================================
// NAVIGATION (AutoRouter)
// =============================================================================
//
// // Signaler un utilisateur
// context.router.push(SignalRoute(
//   type: SignalementType.report,
//   targetId: userId,
//   targetType: "user",
//   title: "Signaler cet utilisateur",
//   reasons: ["Comportement inapproprié", "Spam", "Autre"],
// ));
//
// // Demander une annulation
// context.router.push(SignalRoute(
//   type: SignalementType.cancellation,
//   targetId: reservationId,
//   targetType: "reservation",
//   title: "Annuler la réservation",
//   reasons: ["Changement de programme", "Autre"],
// ));
//
// =============================================================================
// FIREBASE STRUCTURE
// =============================================================================
//
// Collection: signalements
// Document: {signalementId}
//   - type: String (cancellation, report, other)
//   - targetId: String
//   - targetType: String (user, post, comment, reservation)
//   - reason: String
//   - description: String?
//   - reporterId: String
//   - createdAt: Timestamp
//   - status: String (pending, reviewed, resolved)
//
// =============================================================================
