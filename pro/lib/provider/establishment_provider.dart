import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare_pro/provider/founder_provider.dart' show founderRepositoryProvider, founderStatusProvider;
import 'package:wineshare_pro/provider/notification_provider.dart' show myUidProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart' show wineListRepositoryProvider;
import 'package:wineshare_pro/repository/address_locator.dart';
import 'package:wineshare_pro/repository/address_suggester.dart';
import 'package:wineshare_pro/util/quota.dart';

final establishmentRepositoryProvider = Provider((_) => EstablishmentRepository());

/// Fiche du professionnel connecté (`ownerUid == uid`, une seule par compte).
/// `null` = il n'en a pas encore créé — c'est l'état d'un compte qui vient de s'inscrire,
/// pas une erreur.
///
/// Aucune position n'est lue ici : le pro a la permission géoloc depuis l'incrément A, et
/// calculer une distance depuis son téléphone afficherait « 40 m » dans l'aperçu p-096
/// quand il est dans son propre bar.
final myEstablishmentProvider = FutureProvider.autoDispose<EstablishmentModel?>((ref) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  return ref.watch(establishmentRepositoryProvider).byOwner(uid);
});

/// Le compte est Premium si sa fiche le dit (`premium`, écrit par le serveur). L'abonnement se souscrit sur le site, hors
/// de l'app : il est rattaché à l'adresse e-mail du compte, et l'app ne fait que lire cet état.
/// Lu EN DIRECT ([premiumStatusProvider]) : un paiement sur le site prend effet sans relancer l'app. Tant que le flux n'a
/// rien dit (chargement, hors connexion), la fiche déjà lue fait foi.
final isPremiumProvider = Provider.autoDispose<bool>(
    (ref) => ref.watch(premiumStatusProvider).valueOrNull ?? ref.watch(myEstablishmentProvider).valueOrNull?.premium ?? false);

final premiumStatusProvider = StreamProvider.autoDispose<bool>((ref) {
  final uid = ref.watch(myUidProvider);
  if (uid == null) return const Stream.empty();
  return ref.watch(founderRepositoryProvider).watchIsPremium(uid);
});

/// La fiche du compte est une fiche fondateur (`founder`, écrit par le serveur), EN DIRECT : [founderStatusProvider], pas
/// la fiche de [myEstablishmentProvider] lue une fois. Faux pendant le chargement et en cas d'erreur. Reste vrai après
/// l'expiration de l'abonnement : le badge est à vie.
final isFounderProvider = Provider.autoDispose<bool>((ref) => ref.watch(founderStatusProvider).maybeWhen(data: (founder) => founder, orElse: () => false));

/// Le logo de la fiche est la photo de profil du compte pro (`users/{uid}.userProfileImage`, un `SizedImage`
/// lu par les Paramètres, le tchat et les commentaires). `update` du seul champ : le document `users` porte
/// aussi le pseudo et les réglages du compte. `compressedUrl: null` explicite : lu avant `url`, il montrerait
/// l'ancienne photo.
Future<void> setProfileImage(FirebaseFirestore db, {required String uid, required String url}) =>
    db.collection(FsCollections.users).doc(uid).update({'userProfileImage': SizedImage(url: url).toJson()});

/// Rattrapage des comptes dont la fiche avait un logo avant que l'enregistrement le copie : n'écrit que si le
/// compte n'a AUCUNE photo — une photo posée ailleurs n'est jamais écrasée.
Future<void> backfillProfileImage(FirebaseFirestore db, {required String uid, required String? logoUrl}) async {
  if (logoUrl == null) return;
  final image = (await db.collection(FsCollections.users).doc(uid).get()).data()?['userProfileImage'];
  if (image is Map && (image['url'] ?? image['compressedUrl']) != null) return;
  await setProfileImage(db, uid: uid, url: logoUrl);
}

/// Point d'injection des tests de widget (pas de Firebase), sur le modèle de `chatNameSyncProvider`.
final profileImageBackfillProvider = Provider<Future<void> Function(EstablishmentModel)>((ref) {
  return (est) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Future.value();
    return backfillProfileImage(FirebaseFirestore.instance, uid: uid, logoUrl: est.logoUrl);
  };
});

/// Envois Storage de la fiche (logo et photos). Injectable pour les tests du contrôleur.
final mediaStorageProvider = Provider((_) => MediaStorage());

/// Géocodage de l'adresse de la fiche. Injectable pour les tests : jamais le vrai géocodeur ni le réseau.
final addressLocatorProvider = Provider<AddressLocator>((_) => const GeocodingAddressLocator());

/// Suggestions d'adresse sous le champ de la fiche. Injectable pour les tests : jamais le réseau.
final addressSuggesterProvider = Provider((_) => const AddressSuggester());

final wineRepositoryProvider = Provider((_) => WineRepository());
final postRepositoryProvider = Provider((_) => PostRepository());

/// Nombre de lignes de vins montrées dans l'aperçu ; le compteur « 3 / 5 » garde le total vu par le client.
const int kPreviewWines = 3;

/// Avis montrés dans l'aperçu — même plafond que la fiche client (défaut de `fetchByEstablishment`).
const int kPreviewReviews = 2;

/// Carte des vins de l'établissement du compte telle que la voit le client : entrées `wineList` dans
/// l'ordre du pro, plafonnées à [kFreeWineDisplay] sauf compte Premium. Liste vide sans fiche : c'est l'état d'un compte qui
/// vient de s'inscrire, pas une erreur.
final myWinesProvider = FutureProvider.autoDispose<List<WineModel>>((ref) async {
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) return const [];
  final premium = ref.watch(isPremiumProvider);
  final entries = await ref.watch(wineListRepositoryProvider).list(establishment.id);
  return entries.take(premium ? entries.length : kFreeWineDisplay).map((e) => e.toWineModel(establishment.id)).toList();
});

/// Avis de la fiche = les publications faites sur place (`WsReviewCard` prend un `PostModel`).
/// Lecture de `commun`, jamais une requête maison : dupliquer la requête dupliquerait le besoin
/// d'index.
///
/// **L'index composite posts(establishmentId, status, createdAt desc) N'EXISTE PAS sur
/// `wineshare-448aa`** (vérifié le 22/09 : seul posts(authorId, status, createdAt desc) est
/// créé, et la requête part en `FAILED_PRECONDITION`). Aucun `firestore.indexes.json` n'est
/// versionné pour le créer. Tant qu'il manque, la section « Avis » de l'aperçu — et celle de la
/// fiche client — reste vide ; l'agrégat « 4,2 ⭐ sur 87 avis », lui, vient de la fiche et reste
/// juste. L'échec est journalisé plutôt qu'avalé : un aperçu qui casse entièrement pour une
/// section manquante serait pire qu'une section vide.
final myReviewsProvider = FutureProvider.autoDispose<List<PostModel>>((ref) async {
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) return const [];
  try {
    final posts = await ref.watch(postRepositoryProvider).fetchByEstablishment(establishment.id, limit: kPreviewReviews * 3);
    // Une publication sans note n'est pas un avis : la carte l'afficherait « 0/5 » avec cinq
    // étoiles vides, ce qui se lit comme une très mauvaise note au lieu d'une absence de note.
    return posts.where((p) => p.reviewRating > 0).take(kPreviewReviews).toList();
  } catch (e) {
    debugPrint('avis de ${establishment.id} illisibles (index posts manquant ?): $e');
    return const [];
  }
});
