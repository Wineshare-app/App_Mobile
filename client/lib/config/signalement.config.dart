// Objets proposés par le package_signalement (p.22-24 messagerie, p.63 établissement).
//
// Clés fr-FR (`app.report.object.*`) : à traduire via `.tr()` au moment de construire
// la `SignalPage` (brique 7 tchat / brique établissement). Le thème `signal_theme`
// (`SignalementThemeKeys.main`) est déjà enregistré dans `commun/lib/ui/theme/ws_theme.dart`.
//
// Firestore : collection `signalements` alimentée par le package, lue côté admin.

/// Objets signalables, dans l'ordre d'affichage du bottom sheet.
const List<String> kSignalementObjectKeys = [
  'app.report.object.user',
  'app.report.object.content',
  'app.report.object.false-info',
  'app.report.object.impersonation',
];
