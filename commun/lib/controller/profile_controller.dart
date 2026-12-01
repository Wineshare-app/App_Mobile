import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/post_model.dart';
import '../models/public_profile.dart';
import '../repository/follow_repository.dart';
import '../repository/post_repository.dart';
import '../repository/user_repository.dart';

const int profilePageSize = 20;

@immutable
class ProfileState {
  final PublicProfile? profile;
  /// true dès le premier snapshot du doc users (présent ou absent).
  final bool profileLoaded;
  /// Doc users absent/illisible : `profile` vient du snapshot `author` (ou null).
  final bool profileMissing;
  final List<PostModel> posts;
  final bool postsLoaded;
  final bool loadingMore;
  final bool exhausted;
  final bool isFollowing;
  final bool busyFollow;
  final Object? error;
  const ProfileState({this.profile, this.profileLoaded = false, this.profileMissing = false, this.posts = const [], this.postsLoaded = false,
      this.loadingMore = false, this.exhausted = false, this.isFollowing = false, this.busyFollow = false, this.error});

  ProfileState copyWith({PublicProfile? profile, bool? profileLoaded, bool? profileMissing, List<PostModel>? posts, bool? postsLoaded, bool? loadingMore,
      bool? exhausted, bool? isFollowing, bool? busyFollow, Object? error, bool clearError = false, bool clearProfile = false}) =>
      ProfileState(
        profile: clearProfile ? null : (profile ?? this.profile),
        profileLoaded: profileLoaded ?? this.profileLoaded,
        profileMissing: profileMissing ?? this.profileMissing,
        posts: posts ?? this.posts,
        postsLoaded: postsLoaded ?? this.postsLoaded,
        loadingMore: loadingMore ?? this.loadingMore,
        exhausted: exhausted ?? this.exhausted,
        isFollowing: isFollowing ?? this.isFollowing,
        busyFollow: busyFollow ?? this.busyFollow,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Profil public (spec §4) : profil live, posts page 1 live + pagination, follow optimiste. Même patron que FeedController.
class ProfileController extends StateNotifier<ProfileState> {
  final UserRepository _users;
  final PostRepository _posts;
  final FollowRepository _follows;
  final String uid;
  final String? me;
  final PostAuthor? author;
  StreamSubscription<PublicProfile?>? _profileSub;
  StreamSubscription<List<PostModel>>? _latestSub;
  StreamSubscription<bool>? _followSub;
  List<PostModel> _latest = const [];
  List<PostModel> _older = const [];

  ProfileController({required UserRepository users, required PostRepository posts, required FollowRepository follows, required this.uid, this.me, this.author})
      : _users = users, _posts = posts, _follows = follows,
        super(ProfileState(profile: author == null ? null : PublicProfile.fromAuthor(author))) {
    _profileSub = _users.watchProfile(uid).listen((p) {
      state = p == null
          ? state.copyWith(profileLoaded: true, profileMissing: true, profile: author == null ? null : PublicProfile.fromAuthor(author!), clearProfile: author == null)
          : state.copyWith(profile: p, profileLoaded: true, profileMissing: false);
    }, onError: (Object e) => state = state.copyWith(profileLoaded: true, profileMissing: true, error: e));
    _latestSub = _posts.watchByAuthor(uid, limit: profilePageSize).listen((posts) {
      _latest = posts;
      // Page 1 déjà < profilePageSize : pas la peine d'un loadMore() pour l'apprendre (Minor 1).
      _emit(exhausted: posts.length < profilePageSize);
    }, onError: (Object e) => state = state.copyWith(error: e, postsLoaded: true));
    if (me != null && me != uid) {
      _followSub = _follows.watchIsFollowing(me!, uid).listen((v) => state = state.copyWith(isFollowing: v), onError: (Object e) => state = state.copyWith(error: e));
    }
  }

  bool get isMe => me != null && me == uid;
  bool get canFollow => me != null && !isMe && !state.profileMissing;

  void _emit({bool? exhausted}) {
    final seen = _latest.map((p) => p.id).toSet();
    state = state.copyWith(posts: [..._latest, ..._older.where((p) => !seen.contains(p.id))], postsLoaded: true, exhausted: exhausted, clearError: true);
  }

  Future<void> loadMore() async {
    if (!mounted) return;
    if (state.loadingMore || state.exhausted || state.posts.isEmpty) return;
    final last = state.posts.last.createdAt;
    if (last == null) return;
    state = state.copyWith(loadingMore: true);
    try {
      final more = await _posts.fetchOlderByAuthor(uid, before: last, limit: profilePageSize);
      if (!mounted) return;
      _older = [..._older, ...more];
      state = state.copyWith(loadingMore: false, exhausted: more.length < profilePageSize);
      _emit();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loadingMore: false, error: e);
    }
  }

  /// Optimiste (état + followerCount ±1) ; true si rien à signaler (no-op : invité/moi/profil absent/déjà en
  /// cours, ou écriture réussie) ; false uniquement si l'écriture échoue réellement (état restauré).
  Future<bool> toggleFollow() async {
    if (!canFollow || state.busyFollow) return true;
    final was = state.isFollowing;
    _applyFollow(!was);
    state = state.copyWith(busyFollow: true);
    try {
      was ? await _follows.unfollow(me!, uid) : await _follows.follow(me!, uid);
      if (mounted) state = state.copyWith(busyFollow: false);
      return true;
    } catch (e) {
      if (!mounted) return false;
      _applyFollow(was);
      state = state.copyWith(busyFollow: false, error: e);
      return false;
    }
  }

  void _applyFollow(bool following) {
    final p = state.profile;
    final delta = following == state.isFollowing ? 0 : (following ? 1 : -1);
    final count = p == null ? 0 : (p.followerCount + delta).clamp(0, 1 << 31);
    state = state.copyWith(isFollowing: following, profile: p?.copyWith(followerCount: count));
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    _latestSub?.cancel();
    _followSub?.cancel();
    super.dispose();
  }
}
