import 'dart:io';
import 'package:commun/commun.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Position courante (lat, lng) ou null si indisponible/refusée. Injectée pour les tests.
typedef Locate = Future<(double, double)?> Function();

@immutable
class PublishState {
  final File? media;
  final PostMediaType? mediaType;
  final List<EstablishmentModel> establishments;
  final List<WineModel> wines;
  final EstablishmentModel? establishment;

  /// Salon identifié à la place d'un établissement : l'un exclut l'autre.
  final SalonModel? salon;
  final double? detectedDistance;
  final String wineName;
  final String? wineId;
  final double rating;
  final String description;
  final bool loading, uploading;
  final double progress;
  final Object? error;
  const PublishState({this.media, this.mediaType, this.establishments = const [], this.wines = const [], this.establishment, this.salon, this.detectedDistance, this.wineName = '', this.wineId, this.rating = 0, this.description = '', this.loading = false, this.uploading = false, this.progress = 0, this.error});

  PublishState copyWith({File? media, PostMediaType? mediaType, List<EstablishmentModel>? establishments, List<WineModel>? wines, EstablishmentModel? establishment, bool clearEstablishment = false, SalonModel? salon, bool clearSalon = false, double? detectedDistance, bool clearDistance = false, String? wineName, String? wineId, bool clearWineId = false, double? rating, String? description, bool? loading, bool? uploading, double? progress, Object? error, bool clearError = false}) =>
      PublishState(
        media: media ?? this.media, mediaType: mediaType ?? this.mediaType,
        establishments: establishments ?? this.establishments, wines: wines ?? this.wines,
        establishment: clearEstablishment ? null : (establishment ?? this.establishment),
        salon: clearSalon ? null : (salon ?? this.salon),
        detectedDistance: clearDistance ? null : (detectedDistance ?? this.detectedDistance),
        wineName: wineName ?? this.wineName, wineId: clearWineId ? null : (wineId ?? this.wineId),
        rating: rating ?? this.rating, description: description ?? this.description,
        loading: loading ?? this.loading, uploading: uploading ?? this.uploading, progress: progress ?? this.progress,
        error: clearError ? null : (error ?? this.error),
      );

  bool get isDirty => media != null || establishment != null || salon != null || wineName.isNotEmpty || rating > 0 || description.trim().isNotEmpty;
}

/// Brouillon de publication (spec §5) : chargement des référentiels, détection, upload puis création du post.
class PublishController extends StateNotifier<PublishState> {
  final PostRepository posts;
  final MediaStorage storage;
  final EstablishmentRepository establishments;
  final WineRepository wines;
  final Locate locate;
  PublishController({required this.posts, required this.storage, required this.establishments, required this.wines, required this.locate}) : super(const PublishState());

  bool get canPublish => state.media != null && (state.establishment != null || state.salon != null) && state.rating > 0 && state.description.trim().isNotEmpty && !state.uploading;

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final results = await Future.wait([establishments.fetchAll(), wines.fetchAll()]);
      if (!mounted) return;
      state = state.copyWith(establishments: results[0] as List<EstablishmentModel>, wines: results[1] as List<WineModel>, loading: false);
    } catch (e) {
      if (mounted) state = state.copyWith(loading: false, error: e);
    }
  }

  /// Établissement le plus proche (≤ 200 m) si la position est disponible ; ne remplace pas un choix manuel.
  Future<void> detect() async {
    if (state.establishment != null || state.salon != null) return;
    final pos = await locate();
    if (!mounted || pos == null || state.establishment != null || state.salon != null) return;
    final hit = establishments.nearest(state.establishments, lat: pos.$1, lng: pos.$2);
    if (hit != null) state = state.copyWith(establishment: hit.$1, detectedDistance: hit.$2);
  }

  void setMedia(File file, PostMediaType type) => state = state.copyWith(media: file, mediaType: type);
  void selectEstablishment(EstablishmentModel e) => state = state.copyWith(establishment: e, clearSalon: true, clearDistance: true);
  void selectSalon(SalonModel s) => state = state.copyWith(salon: s, clearEstablishment: true, clearDistance: true);
  void setWine(String name, {String? id}) => state = id == null ? state.copyWith(wineName: name, clearWineId: true) : state.copyWith(wineName: name, wineId: id);
  void setRating(double v) => state = state.copyWith(rating: v);
  void setDescription(String v) => state = state.copyWith(description: v);
  List<WineModel> suggestWines(String prefix) => wines.suggest(state.wines, prefix, establishmentId: state.establishment?.id);

  /// Upload (+ vignette vidéo via [thumbnail]) puis création. null en cas d'échec (état restauré, `error` renseigné).
  Future<PostModel?> publish({required String uid, required PostAuthor author, Future<File?> Function(File video)? thumbnail}) async {
    final media = state.media, type = state.mediaType, est = state.establishment, salon = state.salon;
    final place = salon?.toPostSnapshot() ?? est?.toPostSnapshot();
    if (media == null || type == null || place == null || state.uploading) return null;
    state = state.copyWith(uploading: true, progress: 0, clearError: true);
    try {
      final id = posts.newPostId();
      final isVideo = type == PostMediaType.video;
      final mediaPath = 'posts/$uid/$id.${isVideo ? 'mp4' : 'jpg'}';
      final videoUpload = storage.upload(
        path: mediaPath, file: media, contentType: isVideo ? 'video/mp4' : 'image/jpeg',
        onProgress: (p) {
          if (mounted) state = state.copyWith(progress: p);
        },
      );
      String? thumbUrl;
      final thumbPath = isVideo ? 'posts/$uid/${id}_thumb.jpg' : null;
      final String url;
      if (thumbPath == null) {
        url = await videoUpload;
      } else {
        // La vignette se génère et part pendant l'envoi de la vidéo.
        final thumbUpload = () async {
          final thumb = thumbnail == null ? null : await thumbnail(media);
          if (thumb == null) throw StateError('thumbnail'); // pas de post vidéo sans vignette
          return storage.upload(path: thumbPath, file: thumb, contentType: 'image/jpeg');
        }();
        (url, thumbUrl) = await (videoUpload, thumbUpload).wait;
      }
      if (!mounted) {
        // Flux quitté pendant l'upload : ne rien écrire, nettoyer le storage.
        await storage.delete(mediaPath);
        if (thumbPath != null) await storage.delete(thumbPath);
        return null;
      }
      final wineName = state.wineName.trim();
      final post = PostModel(
        id: id, authorId: uid, author: author,
        establishmentId: salon == null ? place.id : '', establishment: place, salonId: salon?.id,
        wineId: state.wineId, wineName: wineName.isEmpty ? null : wineName,
        rating: state.rating, description: state.description.trim(),
        media: [PostMedia(type: type, url: url, thumbnailUrl: thumbUrl)],
        createdAt: DateTime.now(),
      );
      await posts.create(post);
      if (mounted) state = state.copyWith(uploading: false, progress: 1);
      return post;
    } catch (e) {
      if (mounted) state = state.copyWith(uploading: false, progress: 0, error: e);
      return null;
    }
  }
}
