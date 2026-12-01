import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/provider/network_provider.dart';

final notificationRepositoryProvider = Provider((_) => NotificationRepository());

/// Mes notifications internes, en temps réel ; vide pour un invité.
final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final me = ref.watch(myUidProvider);
  if (me == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(notificationRepositoryProvider).watch(me);
});

/// Pastille de la cloche ; 0 tant que la liste n'est pas chargée.
final unreadCountProvider = Provider.autoDispose<int>((ref) => ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0);
