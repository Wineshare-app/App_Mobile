import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';

/// Uid du compte connecté ; `null` hors connexion. Même source que le client (`userProvider`), réactive à
/// la connexion et à la déconnexion, et surchargeable dans les tests sans Firebase.
final myUidProvider = Provider<String?>((ref) => ref.watch(userProvider.select((u) => u.user?.id)));

final notificationRepositoryProvider = Provider((_) => NotificationRepository());

/// Mes notifications internes, en temps réel ; vide hors connexion.
final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final me = ref.watch(myUidProvider);
  if (me == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(notificationRepositoryProvider).watch(me);
});

/// Pastille de la cloche ; 0 tant que la liste n'est pas chargée.
final unreadCountProvider = Provider.autoDispose<int>((ref) => ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0);
