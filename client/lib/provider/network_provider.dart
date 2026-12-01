import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/profile_provider.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';

final friendRepositoryProvider = Provider((_) => FriendRepository());

/// Uid connecté, `null` en invité. Surchargé dans les tests (`userProvider` exige GetIt).
final myUidProvider = Provider<String?>((ref) => ref.watch(userProvider.select((u) => u.user?.id)));

/// `users/{moi}/metadata/metadata.bloquedUsers` : filtré de toutes les listes du réseau et des conversations.
final blockedIdsProvider = Provider<Set<String>>((ref) => {...?ref.watch(userProvider.select((u) => u.metadata?.bloquedUsers))});

/// Toutes mes relations (amis, envoyées, reçues) en un seul flux (spec réseau §2.1).
final friendshipsProvider = StreamProvider.autoDispose<List<Friendship>>((ref) {
  final me = ref.watch(myUidProvider);
  if (me == null) return Stream.value(const []);
  return ref.watch(friendRepositoryProvider).watchMine(me);
});

/// Horodatage absent = écriture serveur en attente, donc la plus récente.
DateTime _at(DateTime? d) => d ?? DateTime(9999);

AsyncValue<List<Friendship>> _mine(Ref ref, FriendStatus status, int Function(Friendship a, Friendship b) compare) {
  final me = ref.watch(myUidProvider);
  final blocked = ref.watch(blockedIdsProvider);
  return ref.watch(friendshipsProvider).whenData((all) => [
        if (me != null)
          for (final f in all)
            if (f.statusFor(me) == status && !blocked.contains(f.other(me))) f,
      ]..sort(compare));
}

/// Amis, les plus récents en tête.
final friendsProvider = Provider.autoDispose((ref) => _mine(ref, FriendStatus.friends, (a, b) => _at(b.acceptedAt).compareTo(_at(a.acceptedAt))));

/// Invitations envoyées puis reçues en attente, les plus anciennes en tête (ordre de p-074).
final sentProvider = Provider.autoDispose((ref) => _mine(ref, FriendStatus.sent, (a, b) => _at(a.sentAt).compareTo(_at(b.sentAt))));
final receivedProvider = Provider.autoDispose((ref) => _mine(ref, FriendStatus.received, (a, b) => _at(a.sentAt).compareTo(_at(b.sentAt))));

/// Ma relation avec [uid] (aussi disponible pour le profil).
final friendStatusProvider = Provider.autoDispose.family<FriendStatus, String>((ref, uid) {
  final me = ref.watch(myUidProvider);
  if (me == null) return FriendStatus.none;
  final id = friendshipId(me, uid);
  for (final f in ref.watch(friendshipsProvider).valueOrNull ?? const <Friendship>[]) {
    if (f.id == id) return f.statusFor(me);
  }
  return FriendStatus.none;
});

/// Une requête `friendsOf` par ligne de résultat affichée (≤ 20). Relancée seulement quand la
/// liste de mes amis change (clé à égalité de valeur), pas à chaque émission du flux des relations.
final mutualFriendsProvider = FutureProvider.autoDispose.family<int, String>((ref, uid) async {
  final me = ref.watch(myUidProvider);
  if (me == null) return 0;
  final mine = ref.watch(friendsProvider.select((v) => ([for (final f in v.valueOrNull ?? const <Friendship>[]) f.other(me)]..sort()).join('|')));
  if (mine.isEmpty) return 0;
  return (await ref.watch(friendRepositoryProvider).friendsOf(uid)).intersection(mine.split('|').toSet()).length;
});

/// Uids dont une action est en cours : tous les gestes de leur ligne sont désactivés (spec §3.5).
/// Pas d'autoDispose : `NetworkActions` le met à jour après ses `await`, même si l'onglet a été démonté.
final networkBusyProvider = StateProvider<Set<String>>((_) => const {});

final userSearchProvider = FutureProvider.autoDispose.family<List<PublicProfile>, String>((ref, query) async {
  final me = ref.watch(myUidProvider);
  if (me == null) return const [];
  final repo = ref.watch(friendRepositoryProvider);
  final exclude = ref.watch(blockedIdsProvider);
  // Algolia (ordre de pertinence, tolérant aux fautes) ; indisponible : recherche par préfixe Firestore d'avant.
  final ids = await ref.watch(searchGatewayProvider).userIds(query.trim().replaceFirst(RegExp(r'^@'), ''));
  return ids == null ? repo.searchUsers(query, me: me, exclude: exclude) : repo.profilesByIds(ids, me: me, exclude: exclude);
});

/// Une écoute par ligne affichée : chaque profil se met à jour en direct.
final networkProfileProvider =
    StreamProvider.autoDispose.family<PublicProfile?, String>((ref, uid) => ref.watch(userRepositoryProvider).watchProfile(uid));
