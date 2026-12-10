import 'dart:async';
import 'dart:io';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/controller/publish_controller.dart';

class _Posts extends PostRepository {
  PostModel? created;
  _Posts() : super(FakeFirebaseFirestore());
  @override
  String newPostId() => 'p-new';
  @override
  Future<void> create(PostModel draft) async => created = draft;
}

class _Storage extends MediaStorage {
  final uploaded = <String>[];
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    uploaded.add(path);
    onProgress?.call(1);
    return 'https://cdn/$path';
  }
}

class _Establishments extends EstablishmentRepository {
  _Establishments() : super(FakeFirebaseFirestore());
  @override
  Future<List<EstablishmentModel>> fetchAll() async => const [EstablishmentModel(id: 'le-barav', name: 'Le Barav', city: 'Paris', lat: 48.8656, lng: 2.3644)];
}

class _Wines extends WineRepository {
  _Wines() : super(FakeFirebaseFirestore());
  @override
  Future<List<WineModel>> fetchAll() async => const [WineModel(id: 'm', name: 'Château Margaux Millésime 2018')];
}

void main() {
  const author = PostAuthor(id: 'me', firstname: 'Anna', lastname: 'Clark');
  final file = File('x.jpg');

  test('load + detect : le lieu à ≤ 50 m est PROPOSÉ (jamais choisi d\'office), hors rayon → rien', () async {
    final c = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => (48.8658, 2.3645));
    await c.load();
    await c.detect();
    expect(c.state.suggested?.id, 'le-barav');
    expect(c.state.establishment, isNull, reason: "l'amateur valide d'un tap (« Oui, c'est ici »)");
    expect(c.state.detectedDistance, lessThan(50));
    final far = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => (48.9, 2.4));
    await far.load();
    await far.detect();
    expect(far.state.suggested, isNull);
    expect(far.state.locationUnavailable, isFalse);
  });

  test('detect : position indisponible ou refusée → locationUnavailable', () async {
    final c = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    await c.detect();
    expect(c.state.locationUnavailable, isTrue);
    expect(c.state.suggested, isNull);
  });

  test('detect() ne touche pas à un choix manuel fait pendant la géolocalisation', () async {
    final locateCompleter = Completer<(double, double)?>();
    final c = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () => locateCompleter.future);
    await c.load();
    final detecting = c.detect();
    c.selectEstablishment(const EstablishmentModel(id: 'manual', name: 'Manuel'));
    locateCompleter.complete((48.8658, 2.3645)); // à 25 m de le-barav
    await detecting;
    expect(c.state.establishment!.id, 'manual');
  });

  test('le lieu vient après : canContinue = média + note + commentaire ; canPublish exige en plus un choix de lieu (lieu, à la maison, sans lieu)', () async {
    final posts = _Posts();
    final storage = _Storage();
    final c = PublishController(posts: posts, storage: storage, establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.photo);
    expect(c.canContinue, isFalse);
    c.setRating(4);
    expect(c.canContinue, isFalse);
    c.setDescription('   ');
    expect(c.canContinue, isFalse);
    c.setWine('Château Margaux Millésime 2018', id: 'm');
    c.setDescription('  Top  ');
    expect(c.canContinue, isTrue);
    expect(c.canPublish, isFalse, reason: 'aucun choix de lieu encore');
    c.selectEstablishment(c.state.establishments.single);
    expect(c.canPublish, isTrue);
    final post = await c.publish(uid: 'me', author: author);
    expect(storage.uploaded, ['posts/me/p-new.jpg']);
    expect(post!.id, 'p-new');
    expect(posts.created!.media.single.url, 'https://cdn/posts/me/p-new.jpg');
    expect(posts.created!.establishment.lat, 48.8656);
    expect(posts.created!.wineId, 'm');
    expect(posts.created!.description, 'Top');
    expect(posts.created!.rating, 4);
    expect(posts.created!.atHome, isNull);
  });

  test('à la maison : ni lieu ni position, caviste d\'achat facultatif et sans position', () async {
    final posts = _Posts();
    final c = PublishController(posts: posts, storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.photo);
    c.setRating(3);
    c.setDescription('Chez moi');
    c.selectAtHome(boughtAt: c.state.establishments.single);
    expect(c.canPublish, isTrue);
    final post = await c.publish(uid: 'me', author: author);
    expect(post!.atHome, isTrue);
    expect(post.establishmentId, '');
    expect(post.establishment.id, '');
    expect(post.establishment.name, '');
    expect(post.establishment.lat, isNull);
    expect(post.boughtAt!.id, 'le-barav');
    expect(post.boughtAt!.lat, isNull, reason: 'aucune position enregistrée');
    // « Cadeau / je ne sais plus » : pas de caviste.
    c.selectAtHome();
    expect(c.state.boughtAt, isNull);
  });

  test('sans lieu (« Passer cette étape ») : la publication part, sans établissement ni « à la maison »', () async {
    final posts = _Posts();
    final c = PublishController(posts: posts, storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.photo);
    c.setRating(5);
    c.setDescription('Top');
    c.selectNoPlace();
    expect(c.canPublish, isTrue);
    final post = await c.publish(uid: 'me', author: author);
    expect(post!.establishmentId, '');
    expect(post.salonId, isNull);
    expect(post.atHome, isNull);
    // Revenir changer de lieu.
    c.clearPlace();
    expect(c.canPublish, isFalse);
  });

  test('un salon à venir ne se tague pas ; un salon en cours, si', () async {
    final c = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    final now = DateTime.now();
    SalonModel salon(Duration start, Duration end) => SalonModel(id: 's', name: 'Salon', startAt: now.add(start), endAt: now.add(end));
    c.selectSalon(salon(const Duration(days: 10), const Duration(days: 12)));
    expect(c.state.salon, isNull);
    c.selectSalon(salon(const Duration(days: -1), const Duration(days: 1)));
    expect(c.state.salon?.id, 's');
  });

  test('publish : échec upload → null, erreur, pas de post créé', () async {
    final posts = _Posts();
    final failing = _FailingStorage();
    final c = PublishController(posts: posts, storage: failing, establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.photo);
    c.selectEstablishment(c.state.establishments.single);
    expect(await c.publish(uid: 'me', author: author), isNull);
    expect(c.state.error, isNotNull);
    expect(c.state.uploading, isFalse);
    expect(posts.created, isNull);
  });

  test('publish : dispose pendant l\'upload → pas de post créé, media supprimé du storage', () async {
    final posts = _Posts();
    final storage = _DisposingStorage();
    final c = PublishController(posts: posts, storage: storage, establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    storage.controller = c;
    await c.load();
    c.setMedia(file, PostMediaType.photo);
    c.selectEstablishment(c.state.establishments.single);
    final result = await c.publish(uid: 'me', author: author);
    expect(result, isNull);
    expect(posts.created, isNull);
    expect(storage.deleted, ['posts/me/p-new.jpg']);
  });

  test('publish : vidéo sans vignette (thumbnailFile null) → échec, pas de post créé', () async {
    final posts = _Posts();
    final storage = _Storage();
    final c = PublishController(posts: posts, storage: storage, establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.video);
    c.selectEstablishment(c.state.establishments.single);
    final result = await c.publish(uid: 'me', author: author, thumbnail: (_) async => null);
    expect(result, isNull);
    expect(posts.created, isNull);
    expect(c.state.error, isNotNull);
  });
  test('publish : la vignette est générée pendant l\'envoi de la vidéo, pas après', () async {
    final posts = _Posts();
    final storage = _GatedStorage();
    final c = PublishController(posts: posts, storage: storage, establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.video);
    c.selectEstablishment(c.state.establishments.single);
    var thumbStarted = false;
    final done = c.publish(uid: 'me', author: author, thumbnail: (_) async {
      thumbStarted = true;
      return file;
    });
    await Future<void>.delayed(Duration.zero);
    expect(thumbStarted, isTrue); // la vidéo n'a pas fini de partir
    expect(posts.created, isNull);
    storage.videoGate.complete();
    final post = await done;
    expect(post!.media.single.thumbnailUrl, 'https://cdn/posts/me/p-new_thumb.jpg');
    expect(post.media.single.url, 'https://cdn/posts/me/p-new.mp4');
  });
}

class _FailingStorage extends MediaStorage {
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async => throw StateError('boom');
}

class _DisposingStorage extends MediaStorage {
  PublishController? controller;
  final deleted = <String>[];
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    onProgress?.call(1);
    controller?.dispose();
    return 'https://cdn/$path';
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class _GatedStorage extends MediaStorage {
  final videoGate = Completer<void>();
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    if (path.endsWith('.mp4')) await videoGate.future;
    return 'https://cdn/$path';
  }
}
