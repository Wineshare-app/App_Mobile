import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../consts/firestore_collections.dart';
import '../models/post_model.dart';

/// Fil global (spec §3.1). Pas de filtre `status` : il exigerait un index composite (status + createdAt).
class PostRepository {
  final FirebaseFirestore _db;
  PostRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _posts => _db.collection(FsCollections.posts);
  Query<Map<String, dynamic>> get _byDate => _posts.orderBy('createdAt', descending: true);
  DocumentReference<Map<String, dynamic>> _like(String uid, String postId) =>
      _db.collection(FsCollections.users).doc(uid).collection(FsCollections.likes).doc(postId);

  /// Un doc malformé (auteur/établissement manquant, type de média inconnu…) est ignoré plutôt que de faire échouer tout le fil.
  PostModel? _parse(DocumentSnapshot<Map<String, dynamic>> doc) {
    try {
      return PostModel.fromDoc(doc);
    } catch (e) {
      debugPrint('post ${doc.id} ignoré: $e');
      return null;
    }
  }

  /// Première page, temps réel (compteurs).
  Stream<List<PostModel>> watchLatest({int limit = 20}) =>
      _byDate.limit(limit).snapshots().map((s) => s.docs.map(_parse).whereType<PostModel>().toList());

  /// Pages suivantes, lecture unique.
  Future<List<PostModel>> fetchOlder({required DateTime before, int limit = 20}) async {
    final snap = await _byDate.startAfter([Timestamp.fromDate(before)]).limit(limit).get();
    return snap.docs.map(_parse).whereType<PostModel>().toList();
  }

  /// Posts publiés d'un auteur (spec §2) — index composite posts(authorId, status, createdAt desc).
  Query<Map<String, dynamic>> _byAuthor(String uid) => _posts
      .where('authorId', isEqualTo: uid)
      .where('status', isEqualTo: 'published')
      .orderBy('createdAt', descending: true);

  Stream<List<PostModel>> watchByAuthor(String uid, {int limit = 20}) =>
      _byAuthor(uid).limit(limit).snapshots().map((s) => s.docs.map(_parse).whereType<PostModel>().toList());

  Future<List<PostModel>> fetchOlderByAuthor(String uid, {required DateTime before, int limit = 20}) async {
    final snap = await _byAuthor(uid).startAfter([Timestamp.fromDate(before)]).limit(limit).get();
    return snap.docs.map(_parse).whereType<PostModel>().toList();
  }

  /// Avis affichés sur la fiche établissement : les publications faites sur place
  /// (auteur, note et description tiennent lieu d'avis) — index composite posts(establishmentId, status, createdAt desc).
  Future<List<PostModel>> fetchByEstablishment(String establishmentId, {int limit = 2}) async {
    final snap = await _posts
        .where('establishmentId', isEqualTo: establishmentId)
        .where('status', isEqualTo: 'published')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(_parse).whereType<PostModel>().toList();
  }

  Future<void> like({required String postId, required String uid}) async {
    if ((await _like(uid, postId).get()).exists) return;
    final batch = _db.batch()
      ..set(_like(uid, postId), {'postId': postId, 'createdAt': FieldValue.serverTimestamp()})
      ..update(_posts.doc(postId), {'likeCount': FieldValue.increment(1)});
    await batch.commit();
  }

  Future<void> unlike({required String postId, required String uid}) async {
    if (!(await _like(uid, postId).get()).exists) return;
    final batch = _db.batch()
      ..delete(_like(uid, postId))
      ..update(_posts.doc(postId), {'likeCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  Stream<Set<String>> watchMyLikes(String uid) => _db
      .collection(FsCollections.users).doc(uid).collection(FsCollections.likes)
      .snapshots().map((s) => s.docs.map((d) => d.id).toSet());

  Future<void> incrementShare(String postId) => _posts.doc(postId).update({'shareCount': FieldValue.increment(1)});

  /// posts/{postId}/shares/{uid} : « ce compte a partagé ce post ». Sa CRÉATION déclenche la notification à l'auteur du post
  /// (une par compte et par publication) ; repartager met seulement `sharedAt` à jour. Les règles n'autorisent que ce champ.
  Future<void> markShared({required String postId, required String uid}) =>
      _posts.doc(postId).collection('shares').doc(uid).set({'sharedAt': FieldValue.serverTimestamp()});

  String newPostId() => _posts.doc().id;

  /// Clé du vin dans `tastedWines` : l'id du catalogue, sinon (vin saisi à la main) le nom ramené à `nom-{minuscules sans accents, a-z0-9 et tirets}`.
  /// Sans cette clé, un vin tapé à la main ne comptait jamais dans « Vins ». null si ni id ni nom exploitable.
  static String? tastedWineKey(String? wineId, String? wineName) {
    if (wineId != null && wineId.trim().isNotEmpty) return wineId.trim();
    const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
    const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
    final lower = (wineName ?? '').trim().toLowerCase();
    final b = StringBuffer();
    for (final c in lower.split('')) {
      final i = from.indexOf(c);
      b.write(i >= 0 ? to[i] : c);
    }
    final slug = b.toString().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? null : 'nom-${slug.length > 80 ? slug.substring(0, 80) : slug}';
  }

  /// posts/{draft.id} — createdAt serveur, compteurs et statut forcés (spec feed §2) + compteurs de l'auteur
  /// (spec profil §2) : postCount +1 ; wineCount +1 si le vin est inédit (users/{uid}/tastedWines/{clé}, voir [tastedWineKey]).
  Future<void> create(PostModel draft) async {
    final user = _db.collection(FsCollections.users).doc(draft.authorId);
    final counters = <String, Object>{'postCount': FieldValue.increment(1)};
    final batch = _db.batch()
      ..set(_posts.doc(draft.id), {
        // establishmentRating : posé après publication seulement (les règles refusent une valeur à la création).
        ...draft.toJson()..remove('id')..remove('establishmentRating'),
        'createdAt': FieldValue.serverTimestamp(),
        'likeCount': 0, 'replyCount': 0, 'shareCount': 0,
        'status': 'published',
      });
    final wineId = tastedWineKey(draft.wineId, draft.wineName);
    if (wineId != null) {
      final tasted = user.collection(FsCollections.tastedWines).doc(wineId);
      if (!(await tasted.get()).exists) {
        batch.set(tasted, {'createdAt': FieldValue.serverTimestamp()});
        counters['wineCount'] = FieldValue.increment(1);
      }
    }
    // set(merge:true) avec une map imbriquée (pas un chemin pointé : `update()` seul le comprend) :
    // crée `users/{authorId}` s'il est absent au lieu de faire échouer tout le batch (C1).
    batch.set(user, {'userData': counters}, SetOptions(merge: true));
    await batch.commit();
  }

  /// Suppression par l'auteur : le post et `postCount` -1. `wineCount` / `tastedWines` restent : un autre post peut porter le même vin.
  Future<void> delete(PostModel post) async {
    final batch = _db.batch()
      ..delete(_posts.doc(post.id))
      ..set(_db.collection(FsCollections.users).doc(post.authorId), {'userData': {'postCount': FieldValue.increment(-1)}}, SetOptions(merge: true));
    await batch.commit();
  }

  /// Édition par l'auteur : description et note seulement (liste blanche des règles Firestore).
  Future<void> updateContent({required String postId, required String description, required double rating}) =>
      _posts.doc(postId).update({'description': description, 'rating': rating});

  /// Note d'expérience posée par l'auteur après publication (écran de succès) : le seul champ écrit.
  Future<void> rateExperience({required String postId, required int note}) {
    assert(note >= 1 && note <= 5, 'note hors 1..5');
    return _posts.doc(postId).update({'establishmentRating': note});
  }
}
