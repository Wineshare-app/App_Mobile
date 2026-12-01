import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import '../consts/firestore_collections.dart';
import '../models/public_profile.dart';
import '../models/user_app_data.dart';
import '../utils/referral_code.dart';

final _pseudoFormat = RegExp(r'^[a-zA-Z0-9._]{3,20}$');

/// Format du pseudo, commun aux deux apps et aux règles Firestore : 3 à 20 caractères, sans espace.
bool isValidPseudo(String pseudo) => _pseudoFormat.hasMatch(pseudo);

/// Le pseudo est déjà réservé par un autre compte.
class PseudoTakenException implements Exception {
  final String pseudo;
  PseudoTakenException(this.pseudo);
  @override
  String toString() => 'PseudoTakenException($pseudo)';
}

class UserRepository {
  final FirebaseFirestore _db;
  UserRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection(FsCollections.users).doc(uid);
  DocumentReference<Map<String, dynamic>> _security(String uid) => _user(uid).collection(FsCollections.metadata).doc("security");
  DocumentReference<Map<String, dynamic>> _metadata(String uid) => _user(uid).collection(FsCollections.metadata).doc("metadata");

  /// Enregistre le profil. Le pseudo (lettres, chiffres, « . » et « _ », 3 à 20) est unique sans tenir compte de la casse :
  /// il est réservé dans pseudos/{pseudoEnMinuscules} = {uid}, dans la même transaction que users/{uid}.
  /// Lève [PseudoTakenException] s'il appartient à un autre compte, [ArgumentError] s'il est mal formé.
  Future<void> updateProfile({required String uid, required String firstname, required String lastname, String? pseudo, DateTime? birthdate, String? city, String? bio}) async {
    if (pseudo != null && !isValidPseudo(pseudo)) throw ArgumentError.value(pseudo, 'pseudo', 'format invalide');
    final lower = pseudo?.toLowerCase();
    final userRef = _user(uid);
    await _db.runTransaction<void>((tx) async {
      final oldLower = (await tx.get(userRef)).data()?["pseudoLower"] as String?;
      if (lower != null && lower != oldLower) {
        final taken = await tx.get(_db.collection(FsCollections.pseudos).doc(lower));
        if (taken.exists && taken.data()?["uid"] != uid) throw PseudoTakenException(pseudo!);
        tx.set(taken.reference, {"uid": uid});
      }
      if (oldLower != null && oldLower != lower) tx.delete(_db.collection(FsCollections.pseudos).doc(oldLower));
      tx.update(userRef, {
        "firstname": firstname,
        "lastname": lastname,
        "pseudo": pseudo,
        "pseudoLower": lower,
        "birthdate": birthdate == null ? null : Timestamp.fromDate(birthdate),
        "userData.city": city,
        "userData.bio": bio,
      });
    });
  }

  Future<void> updateProfileImage({required String uid, required String url, required String compressedUrl}) =>
      _user(uid).update({"userProfileImage": SizedImage(url: url, compressedUrl: compressedUrl).toJson(), "profileImage": url});

  /// Le gating du skeleton lit users/{uid}/metadata/security.profilCompleted.
  Future<void> markProfilCompleted(String uid) async {
    await _security(uid).update({"profilCompleted": true});
    await _user(uid).update({"profilCompleted": true});
  }

  /// Génère et réserve un code unique dans referral_codes/{code} (transaction). Idempotent si déjà attribué.
  Future<String> ensureReferralCode(String uid) async {
    final existing = (await _user(uid).get()).data()?["userData"]?["referralCode"] as String?;
    if (existing != null) return existing;
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = generateReferralCode();
      final ref = _db.collection(FsCollections.referralCodes).doc(code);
      final claimed = await _db.runTransaction<bool>((tx) async {
        if ((await tx.get(ref)).exists) return false;
        tx.set(ref, {"uid": uid, "createdAt": FieldValue.serverTimestamp()});
        tx.update(_user(uid), {"userData.referralCode": code});
        return true;
      });
      if (claimed) return code;
    }
    throw StateError("referral code collision x5"); // 32^6 codes possibles : cinq collisions de suite sont improbables.
  }

  /// Applique un code de parrainage ; false si inconnu ou si c'est le sien. L'attribution des points = brique 6.
  Future<bool> applyReferredByCode({required String uid, required String code}) async {
    final normalized = code.toUpperCase();
    if (!isValidReferralCode(normalized)) return false;
    final doc = await _db.collection(FsCollections.referralCodes).doc(normalized).get();
    if (!doc.exists || doc.data()?["uid"] == uid) return false;
    await _user(uid).update({"userData.referredByCode": normalized});
    return true;
  }

  Future<void> blockUser({required String uid, required String blockedUid}) =>
      _metadata(uid).update({"bloquedUsers": FieldValue.arrayUnion([blockedUid])});

  Future<void> unblockUser({required String uid, required String blockedUid}) =>
      _metadata(uid).update({"bloquedUsers": FieldValue.arrayRemove([blockedUid])});

  /// Profil public en temps réel ; null si le doc manque ou est illisible (mode dégradé côté contrôleur).
  Stream<PublicProfile?> watchProfile(String uid) =>
      _db.collection(FsCollections.users).doc(uid).snapshots().map((d) {
        final data = d.data();
        if (!d.exists || data == null) return null;
        try {
          return PublicProfile.fromUser(uid, UserModel<UserAppData>.fromJson(data, (j) => UserAppData.fromJson((j as Map<String, dynamic>?) ?? {})));
        } catch (e) {
          debugPrint('profil $uid illisible: $e');
          return null;
        }
      });

  Future<List<UserModel<UserAppData>>> fetchUsersByIds(List<String> ids) async {
    final result = <UserModel<UserAppData>>[];
    for (var i = 0; i < ids.length; i += 30) {
      final chunk = ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30);
      final snap = await _db.collection(FsCollections.users).where(FieldPath.documentId, whereIn: chunk).get();
      result.addAll(snap.docs.map((d) => UserModel<UserAppData>.fromJson(d.data(), (j) => UserAppData.fromJson((j as Map<String, dynamic>?) ?? {}))));
    }
    return result;
  }
}
