import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/model/conversation.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';

/// Conversations du compte, les plus récentes d'abord ; `null` pendant le chargement (`tchatList == null` :
/// package pas encore initialisé).
///
/// Source : `tchatListProvider` du package, qui lance aussi l'écoute des statuts « en ligne », mais filtrée par
/// nous depuis `allTchat` (`conversationTchats`) : le filtre du package dépend de l'horloge du téléphone.
/// Surchargé dans les tests : le provider du package écoute FirebaseAuth.
final conversationsProvider = Provider.autoDispose<List<Conversation>?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return const [];
  final tchats = ref.watch(tchatListProvider(uid));
  final cached = tchats.tchatList;
  if (cached == null) return null;
  return [for (final t in conversationTchats(cached: cached, all: tchats.allTchat, me: uid)) Conversation.from(t, uid)];
});

final userRepositoryProvider = Provider((_) => UserRepository());

/// Profil public du correspondant (nom, avatar, badges), en temps réel.
final participantProfileProvider =
    StreamProvider.autoDispose.family<PublicProfile?, String>((ref, uid) => ref.watch(userRepositoryProvider).watchProfile(uid));

/// Profil d'un particulier en lecture seule (R14) : sans `me`, aucun abonnement n'est lu (règles 137-143).
final peerProfileControllerProvider = StateNotifierProvider.autoDispose.family<ProfileController, ProfileState, String>(
    (ref, uid) => ProfileController(users: ref.watch(userRepositoryProvider), posts: ref.watch(postRepositoryProvider), follows: FollowRepository(), uid: uid));

/// Le package signe ses pushs avec `pseudo ?? firstname` du compte (message_controller.dart) : un compte pro
/// n'en a pas. Son pseudo suit donc le nom de sa fiche (« Le Barav vous a envoyé un nouveau message »).
Future<void> syncChatDisplayName(FirebaseFirestore db, {required String uid, required String name}) async {
  if (name.trim().isEmpty) return;
  final ref = db.collection(FsCollections.users).doc(uid);
  if ((await ref.get()).data()?['pseudo'] == name) return;
  await ref.update({'pseudo': name});
}

/// Point d'injection pour les tests de widget (`messages_tab_page_test.dart` n'a pas de Firebase) :
/// surchargé par un no-op ; en production, synchronise le pseudo du compte connecté sur le nom de sa fiche.
final chatNameSyncProvider = Provider<Future<void> Function(EstablishmentModel)>((ref) {
  return (est) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Future.value();
    return syncChatDisplayName(FirebaseFirestore.instance, uid: uid, name: est.name);
  };
});
