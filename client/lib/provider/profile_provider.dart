import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/provider/feed_provider.dart';

final userRepositoryProvider = Provider((_) => UserRepository());
final followRepositoryProvider = Provider((_) => FollowRepository());

/// Id de la fiche dont `uid` est propriétaire, sinon null : le profil d'un gérant redirige vers sa fiche (spec profil v2 §4.2).
final ownedEstablishmentProvider = FutureProvider.autoDispose.family<String?, String>(
    (ref, uid) async => (await ref.watch(establishmentRepositoryProvider).byOwner(uid))?.id);

/// Un contrôleur par profil ouvert ; recréé à la connexion/déconnexion (`me` = uid courant via userProvider, testable sans FirebaseAuth).
final profileControllerProvider = StateNotifierProvider.autoDispose.family<ProfileController, ProfileState, ({String uid, PostAuthor? author})>((ref, arg) {
  final me = ref.watch(userProvider.select((u) => u.user?.id));
  return ProfileController(
    users: ref.watch(userRepositoryProvider),
    posts: ref.watch(postRepositoryProvider),
    follows: ref.watch(followRepositoryProvider),
    uid: arg.uid,
    me: me,
    author: arg.author,
  );
});
