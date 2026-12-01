import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/post_model.dart';
import '../repository/post_repository.dart';

const int feedPageSize = 20;

@immutable
class FeedState {
  final List<PostModel> posts;
  final Set<String> likedIds;
  final Set<String> blockedIds;
  /// true dès le premier snapshot de la première page (même vide) — distingue « chargement » de « fil vide ».
  final bool loaded;
  final bool loadingMore;
  final bool exhausted;
  final Object? error;
  const FeedState({this.posts = const [], this.likedIds = const {}, this.blockedIds = const {}, this.loaded = false, this.loadingMore = false, this.exhausted = false, this.error});

  /// Posts affichés : sans les auteurs bloqués.
  List<PostModel> get visible => posts.where((p) => !blockedIds.contains(p.authorId)).toList();

  FeedState copyWith({List<PostModel>? posts, Set<String>? likedIds, Set<String>? blockedIds, bool? loaded, bool? loadingMore, bool? exhausted, Object? error, bool clearError = false}) =>
      FeedState(
        posts: posts ?? this.posts,
        likedIds: likedIds ?? this.likedIds,
        blockedIds: blockedIds ?? this.blockedIds,
        loaded: loaded ?? this.loaded,
        loadingMore: loadingMore ?? this.loadingMore,
        exhausted: exhausted ?? this.exhausted,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Première page en stream (temps réel) + pages plus anciennes statiques (spec §3.2).
class FeedController extends StateNotifier<FeedState> {
  final PostRepository _repo;
  final String? uid;
  StreamSubscription<List<PostModel>>? _latestSub;
  StreamSubscription<Set<String>>? _likesSub;
  List<PostModel> _latest = const [];
  List<PostModel> _older = const [];

  FeedController(this._repo, {this.uid, Set<String> blockedIds = const {}}) : super(FeedState(blockedIds: blockedIds)) {
    _latestSub = _repo.watchLatest(limit: feedPageSize).listen((posts) {
      _latest = posts;
      _emit();
    }, onError: (Object e) => state = state.copyWith(error: e, loaded: true));
    if (uid != null) _likesSub = _repo.watchMyLikes(uid!).listen((ids) => state = state.copyWith(likedIds: ids));
  }

  void _emit() {
    final seen = _latest.map((p) => p.id).toSet();
    state = state.copyWith(posts: [..._latest, ..._older.where((p) => !seen.contains(p.id))], loaded: true, clearError: true);
  }

  Future<void> loadMore() async {
    if (state.loadingMore || state.exhausted || state.posts.isEmpty) return;
    final last = state.posts.last.createdAt;
    if (last == null) return;
    state = state.copyWith(loadingMore: true);
    try {
      final more = await _repo.fetchOlder(before: last, limit: feedPageSize);
      if (!mounted) return;
      _older = [..._older, ...more];
      state = state.copyWith(loadingMore: false, exhausted: more.length < feedPageSize);
      _emit();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loadingMore: false, error: e);
    }
  }

  /// Pull-to-refresh : la première page est déjà live ; on oublie seulement les pages anciennes.
  Future<void> refresh() async {
    _older = const [];
    state = state.copyWith(exhausted: false);
    _emit();
  }

  /// Post supprimé : la première page (live) le perd seule, les pages anciennes (statiques) l'oublient ici.
  void forget(String postId) {
    _older = _older.where((p) => p.id != postId).toList();
    _emit();
  }

  void setBlocked(Set<String> ids) => state = state.copyWith(blockedIds: ids);

  /// Optimiste ; false si invité ou si l'écriture a échoué (état restauré).
  Future<bool> toggleLike(PostModel post) async {
    final u = uid;
    if (u == null) return false;
    final liked = state.likedIds.contains(post.id);
    _applyLike(post.id, !liked);
    try {
      liked ? await _repo.unlike(postId: post.id, uid: u) : await _repo.like(postId: post.id, uid: u);
      return true;
    } catch (_) {
      if (!mounted) return false;
      _applyLike(post.id, liked);
      return false;
    }
  }

  void _applyLike(String postId, bool liked) {
    final ids = {...state.likedIds};
    liked ? ids.add(postId) : ids.remove(postId);
    List<PostModel> bump(List<PostModel> l) =>
        l.map((p) => p.id == postId ? p.copyWith(likeCount: p.likeCount + (liked ? 1 : -1)) : p).toList();
    _latest = bump(_latest);
    _older = bump(_older);
    state = state.copyWith(likedIds: ids);
    _emit();
  }

  @override
  void dispose() {
    _latestSub?.cancel();
    _likesSub?.cancel();
    super.dispose();
  }
}
