import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Flux de la session Firebase (surchargeable dans les tests sans Firebase).
final authUserProvider = Provider<Stream<User?>>((_) => FirebaseAuth.instance.authStateChanges());

/// `userProvider` du skeleton ne lit `authStateChanges` qu'au lancement : si la session Firebase disparaît ailleurs que par
/// `AccountActions.logout`, il garde un uid périmé. Ici, il est vidé dès que l'utilisateur Firebase devient nul.
/// À regarder (`ref.watch`) depuis un écran connecté.
final authSessionSyncProvider = Provider<void>((ref) {
  final sub = ref.watch(authUserProvider).where((u) => u == null).listen((_) => ref.read(userProvider).clear());
  ref.onDispose(sub.cancel);
});
