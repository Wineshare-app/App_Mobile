import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// `true` si la fiche a un propriétaire à qui écrire, et que ce n'est pas moi (spec messagerie §4).
bool canMessageOwner(String? ownerUid, String? myUid) => ownerUid != null && ownerUid.isNotEmpty && ownerUid != myUid;

/// Contrôleur du chat côté client (spec messagerie §4) : un correspondant propriétaire d'un
/// établissement s'affiche sous le nom et le logo de sa fiche, jamais sous son nom de compte.
class WsTchatController extends TchatController {
  final FirebaseFirestore? _db;
  WsTchatController([this._db]);

  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;

  @override
  Future<Map<String, dynamic>> getUserData(String userId) =>
      // chatUserDataSafe : lecture en échec ou champ mal typé = correspondant dégradé, jamais une exception (le vocal reçu
      // planterait sinon tant que l'expéditeur manque dans la liste du chat).
      chatUserDataSafe(() => _read(userId), memberLabel: 'app.messages.member'.tr());

  Future<Map<String, dynamic>> _read(String userId) async {
    final user = (await _firestore.collection(FsCollections.users).doc(userId).get()).data() ?? {};
    EstablishmentModel? establishment;
    try {
      establishment = await EstablishmentRepository(_firestore).byOwner(userId);
    } catch (e) {
      // Fiche illisible : on garde le nom du compte plutôt que de casser l'en-tête de la conversation.
      debugPrint('fiche du propriétaire $userId illisible: $e');
    }
    // kosmos_chat affiche le pseudo avant le prénom : chatUserData (appelée par chatUserDataSafe) le masque pour montrer
    // le nom (maquettes) et replie sur nom, pseudo puis « Membre WineShare » : « utilisateur supprimé » seulement si le
    // document n'existe pas.
    if (establishment == null) return user;
    return {
      ...user,
      'firstname': establishment.name,
      'lastname': '',
      'pseudo': null,
      'userProfileImage': establishment.logoUrl == null ? null : {'url': establishment.logoUrl},
    };
  }
}
