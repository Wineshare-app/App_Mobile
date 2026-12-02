import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/repository/kyb_repository.dart';

final kybRepositoryProvider = Provider((_) => KybRepository(FirebaseFirestore.instance, MediaStorage()));

/// Uid du compte connecté, lu directement sur Firebase Auth (réactif à la connexion et à la déconnexion). Pas
/// `myUidProvider` : sur la route racine `kyb`, au démarrage à froid, `userProvider` du skeleton n'est pas encore chargé.
final kybUidProvider = StreamProvider<String?>((_) => FirebaseAuth.instance.authStateChanges().map((u) => u?.uid).distinct());

/// Dossier KYB du compte connecté, en temps réel ; `null` sans dossier ou hors connexion. En chargement tant que
/// l'uid n'est pas connu (jamais un « aucun dossier » provisoire, qui afficherait le formulaire). Lié à l'uid : un
/// autre compte connecté ensuite ne voit jamais le dossier ni le motif du précédent. Riverpod garde néanmoins la
/// valeur précédente dans l'état de chargement : lire via `when` ou `isLoading`, pas `valueOrNull` seul.
final kybDossierProvider = StreamProvider.autoDispose<KybDossier?>((ref) async* {
  final uid = await ref.watch(kybUidProvider.future);
  if (uid == null) {
    yield null;
    return;
  }
  yield* ref.watch(kybRepositoryProvider).watch(uid);
});

/// Fiches sans propriétaire, lues une fois pour la recherche « Récupérer mon établissement » (le filtre par saisie est local).
final claimableEstablishmentsProvider = FutureProvider.autoDispose<List<EstablishmentModel>>((ref) => ref.watch(kybRepositoryProvider).claimable());

/// Nom de la fiche qu'un dossier demande à récupérer ; `null` si elle est introuvable.
final claimedEstablishmentNameProvider = FutureProvider.autoDispose.family<String?, String>((ref, id) => ref.watch(kybRepositoryProvider).establishmentName(id));
