import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare/config/skeleton_config.dart' show kCloudRegion;
import 'package:wineshare/model/friendship.dart';

/// Refus d'une demande d'ami par la fonction serveur `declineFriendRequest`, avec l'uid de l'expéditeur.
typedef DeclineCall = Future<void> Function(String uid);

/// Profils renvoyés au plus par une recherche de personnes (comme les 20 lectures par préfixe).
const int kUserSearchMax = 20;

/// Réseau d'amis (spec réseau §2-3.1). `userData.friendCount` suit les amitiés acceptées, dans la
/// même transaction, sur les deux comptes : transaction et non lecture + batch, car les deux
/// personnes peuvent agir en même temps (un retrait croisé décrémenterait deux fois).
class FriendRepository {
  final FirebaseFirestore _db;
  final DeclineCall _declineCall;

  /// `declineCall` injectable pour les tests. Par défaut la fonction serveur, résolue au PREMIER refus seulement :
  /// les tests n'initialisent pas Firebase.
  FriendRepository([FirebaseFirestore? db, DeclineCall? declineCall]) : _db = db ?? FirebaseFirestore.instance, _declineCall = declineCall ?? _declineCallable;

  static Future<void> _declineCallable(String uid) async {
    await FirebaseFunctions.instanceFor(region: kCloudRegion).httpsCallable('declineFriendRequest').call({'uid': uid});
  }

  CollectionReference<Map<String, dynamic>> get _friendships => _db.collection(kFriendships);
  DocumentReference<Map<String, dynamic>> _pair(String a, String b) => _friendships.doc(friendshipId(a, b));
  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection(FsCollections.users).doc(uid);

  Stream<List<Friendship>> watchMine(String me) =>
      _friendships.where('participants', arrayContains: me).snapshots().map((s) => s.docs.map(Friendship.fromDoc).toList());

  /// Ce qui a été ÉCRIT : `sent` (invitation créée), `friends` (invitation reçue de [uid], acceptée),
  /// `none` (déjà envoyée, déjà amis, ou soi-même : rien d'écrit, donc aucun push à envoyer).
  Future<FriendStatus> invite(String me, String uid) async {
    if (me == uid) return FriendStatus.none;
    return _db.runTransaction((tx) async {
      final ref = _pair(me, uid);
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(ref, {'participants': [me, uid]..sort(), 'from': me, 'to': uid, 'status': 'pending', 'sentAt': FieldValue.serverTimestamp()});
        return FriendStatus.sent;
      }
      if (Friendship.fromDoc(snap).statusFor(me) != FriendStatus.received) return FriendStatus.none;
      await _accept(tx, ref, me, uid);
      return FriendStatus.friends;
    });
  }

  /// Invitation reçue de [uid] → amitié ; `false` si elle n'existe plus (annulée entre-temps).
  Future<bool> accept(String me, String uid) => _db.runTransaction((tx) async {
        final ref = _pair(me, uid);
        final snap = await tx.get(ref);
        if (!snap.exists || Friendship.fromDoc(snap).statusFor(me) != FriendStatus.received) return false;
        await _accept(tx, ref, me, uid);
        return true;
      });

  /// Invitation envoyée par moi et toujours en attente → `sentAt` = maintenant ; `false` si elle a été
  /// acceptée, refusée ou annulée entre-temps (transaction). Le délai de 24 h est porté par l'écran.
  Future<bool> resend(String me, String uid) => _db.runTransaction((tx) async {
        final ref = _pair(me, uid);
        final snap = await tx.get(ref);
        if (!snap.exists || Friendship.fromDoc(snap).statusFor(me) != FriendStatus.sent) return false;
        tx.update(ref, {'sentAt': FieldValue.serverTimestamp()});
        return true;
      });

  /// REFUSE la demande reçue de [uid] : la fonction serveur `declineFriendRequest` vérifie que l'appelant en est le destinataire,
  /// supprime la demande et notifie [uid] (« a refusé votre demande d'ami »). Seul le serveur sait que c'est un refus et non une
  /// annulation, d'où l'appel plutôt qu'un `unlink`. Une demande qui n'est plus en attente (annulée, déjà acceptée) : sans effet.
  Future<void> decline(String uid) => _declineCall(uid);

  /// Supprime la relation quel que soit son état (annuler, retirer, bloquer ; le refus passe par `decline`), −1 sur les deux
  /// comptes si c'était une amitié ; sans effet s'il n'y a rien. Appelé par `PostActions.block` (tm-profil).
  Future<void> unlink(String me, String uid) => _db.runTransaction((tx) async {
        final ref = _pair(me, uid);
        final snap = await tx.get(ref);
        if (!snap.exists) return;
        final existing = Friendship.fromDoc(snap).accepted ? await _existingUsers(tx, [me, uid]) : const <DocumentReference<Map<String, dynamic>>>[];
        tx.delete(ref);
        for (final u in existing) {
          tx.update(u, _friendCount(-1));
        }
      });

  /// Amis acceptés de [uid] (amis en commun). Index composite participants CONTAINS + status.
  Future<Set<String>> friendsOf(String uid) async {
    final snap = await _friendships.where('participants', arrayContains: uid).where('status', isEqualTo: 'accepted').get();
    return {for (final d in snap.docs) Friendship.fromDoc(d).other(uid)};
  }

  /// 3 requêtes préfixe Firestore sur le premier mot (prénom et nom en initiale majuscule, pseudo
  /// via `pseudoLower`, « @ » initial retiré), les mots suivants filtrés localement sur « prénom nom pseudo » ;
  /// 60 lectures au plus.
  /// Repli quand la recherche Algolia est indisponible (`userSearchProvider`) ; sinon voir [profilesByIds].
  Future<List<PublicProfile>> searchUsers(String query, {required String me, Set<String> exclude = const {}}) async {
    final q = query.trim().replaceFirst(RegExp(r'^@'), '').trim();
    if (q.length < 2) return const [];
    final words = q.split(RegExp(r'\s+'));
    final first = words.first;
    final capitalized = first[0].toUpperCase() + first.substring(1);
    final snaps = await Future.wait([_prefix('firstname', capitalized), _prefix('lastname', capitalized), _prefix('pseudoLower', first.toLowerCase())]);
    final seen = <String>{me, ...exclude};
    final result = <PublicProfile>[];
    for (final d in snaps.expand((s) => s.docs)) {
      final p = seen.add(d.id) ? _publicProfile(d) : null;
      if (p == null) continue;
      final haystack = normalize('${p.displayName} ${p.pseudo ?? ''}');
      if (words.skip(1).every((w) => haystack.contains(normalize(w)))) result.add(p);
    }
    return result;
  }

  /// Profils de [ids], DANS CET ORDRE (pertinence de la recherche externe), avec les exclusions de
  /// [searchUsers] : moi, [exclude] (retirés avant la lecture, donc hors des [kUserSearchMax]), comptes
  /// pro, documents absents ou illisibles. `whereIn` sur l'id de document, 10 par requête.
  Future<List<PublicProfile>> profilesByIds(List<String> ids, {required String me, Set<String> exclude = const {}}) async {
    final wanted = ({...ids}..removeAll({me, ...exclude})).take(kUserSearchMax).toList();
    final snaps = await Future.wait([
      for (var i = 0; i < wanted.length; i += 10)
        _db.collection(FsCollections.users).where(FieldPath.documentId, whereIn: wanted.skip(i).take(10).toList()).get(),
    ]);
    final byId = {for (final d in snaps.expand((s) => s.docs)) d.id: d};
    return [
      for (final id in wanted)
        if (byId[id] case final d?)
          if (_publicProfile(d) case final p?) p,
    ];
  }

  /// `null` pour un compte pro ou un document illisible.
  PublicProfile? _publicProfile(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    if (d.data()['userType'] == 'pro') return null;
    try {
      return PublicProfile.fromUser(d.id, UserModel<UserAppData>.fromJson(d.data(), (j) => UserAppData.fromJson((j as Map<String, dynamic>?) ?? {})));
    } catch (e) {
      debugPrint('profil ${d.id} illisible: $e');
      return null;
    }
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _prefix(String field, String value) =>
      _db.collection(FsCollections.users).where(field, isGreaterThanOrEqualTo: value).where(field, isLessThan: '$value\uf8ff').limit(20).get();

  /// Lectures d'abord (règle des transactions), puis écritures. Le compteur n'est écrit que sur un
  /// compte existant, par `update` (chemin pointé) : un `set(merge)` recréerait le document d'un compte
  /// supprimé et relancerait `onCreateUser`.
  Future<void> _accept(Transaction tx, DocumentReference<Map<String, dynamic>> ref, String me, String uid) async {
    final existing = await _existingUsers(tx, [me, uid]);
    tx.update(ref, {'status': 'accepted', 'acceptedAt': FieldValue.serverTimestamp()});
    for (final u in existing) {
      tx.update(u, _friendCount(1));
    }
  }

  Future<List<DocumentReference<Map<String, dynamic>>>> _existingUsers(Transaction tx, List<String> uids) async {
    final result = <DocumentReference<Map<String, dynamic>>>[];
    for (final uid in uids) {
      if ((await tx.get(_user(uid))).exists) result.add(_user(uid));
    }
    return result;
  }

  static Map<String, dynamic> _friendCount(int delta) => {'userData.friendCount': FieldValue.increment(delta)};
}
