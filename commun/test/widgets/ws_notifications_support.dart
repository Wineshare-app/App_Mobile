import 'package:commun/commun.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Libellés français de test : commun ne traduit rien, chaque app passe les siens.
final testLabels = WsNotificationsLabels(
  title: 'Notifications',
  emptyTitle: 'Aucune notification',
  emptyMessage: 'Vous êtes à jour !',
  errorTitle: 'Impossible de charger les notifications',
  errorMessage: 'Vérifiez votre connexion.',
  retry: 'Réessayer',
  ageNow: 'À l\'instant',
  ageMinutes: (m) => '${m}min',
  ageHours: (h) => '${h}h',
  ageDays: (d) => '${d}j',
  excerpt: (text) => '“$text”',
);

AppNotification notif(
  String id, {
  String type = 'like',
  String title = 'Arnaud Doe',
  String body = 'a aimé votre publication.',
  Duration ago = const Duration(minutes: 25),
  bool isRead = false,
  String? excerpt,
  String? actorId = 'arnaud',
}) =>
    AppNotification(id: id, type: type, title: title, body: body, excerpt: excerpt, actorId: actorId, sendAt: DateTime.now().subtract(ago), isRead: isRead);

typedef Notifications = AsyncValue<List<AppNotification>>;
