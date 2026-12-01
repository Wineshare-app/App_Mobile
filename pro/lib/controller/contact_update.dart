import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';

/// Nom du contact du compte pro (page « Mon compte »). `update` des deux seuls champs : le document `users` porte
/// aussi le pseudo (= nom de la fiche, voir `messages_provider.dart`) et la photo, qu'un `set` ou
/// `UserRepository.updateProfile` (pseudo au format client, sans espace) effacerait ou refuserait.
Future<void> updateContactName(FirebaseFirestore db, {required String uid, required String firstname, required String lastname}) =>
    db.collection(FsCollections.users).doc(uid).update({'firstname': firstname.trim(), 'lastname': lastname.trim()});
