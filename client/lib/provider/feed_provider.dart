import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';

final postRepositoryProvider = Provider((_) => PostRepository());
final commentRepositoryProvider = Provider((_) => CommentRepository());
final establishmentRepositoryProvider = Provider((_) => EstablishmentRepository());
final wineRepositoryProvider = Provider((_) => WineRepository());
final mediaStorageProvider = Provider((_) => MediaStorage());

/// Recréé quand l'utilisateur ou sa liste de bloqués change (le fil repart de la première page — acceptable).
final feedControllerProvider = StateNotifierProvider.autoDispose<FeedController, FeedState>((ref) {
  ref.watch(userProvider.select((u) => u.user?.id)); // déclencheur de rebuild connexion/déconnexion
  final blockedKey = ref.watch(userProvider.select((u) => (u.metadata?.bloquedUsers ?? const <String>[]).join(',')));
  final uid = FirebaseAuth.instance.currentUser?.uid;
  return FeedController(ref.watch(postRepositoryProvider), uid: uid, blockedIds: blockedKey.isEmpty ? const {} : blockedKey.split(',').toSet());
});
