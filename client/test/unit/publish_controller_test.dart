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

  test('load + detect : établissement à 25 m détecté, hors rayon → null', () async {
    final c = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => (48.8658, 2.3645));
    await c.load();
    await c.detect();
    expect(c.state.establishment?.id, 'le-barav');
    expect(c.state.detectedDistance, lessThan(50));
    final far = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () async => (48.9, 2.4));
    await far.load();
    await far.detect();
    expect(far.state.establishment, isNull);
  });

  test('detect() ne remplace pas un choix manuel fait pendant la géolocalisation', () async {
    final locateCompleter = Completer<(double, double)?>();
    final c = PublishController(posts: _Posts(), storage: _Storage(), establishments: _Establishments(), wines: _Wines(), locate: () => locateCompleter.future);
    await c.load();
    final detecting = c.detect();
    c.selectEstablishment(const EstablishmentModel(id: 'manual', name: 'Manuel'));
    locateCompleter.complete((48.8658, 2.3645)); // à 25 m de le-barav
    await detecting;
    expect(c.state.establishment!.id, 'manual');
    expect(c.state.detectedDistance, isNull);
  });

  test('canPublish exige média, établissement, note et commentaire ; publish upload puis crée le post', () async {
    final posts = _Posts();
    final storage = _Storage();
    final c = PublishController(posts: posts, storage: storage, establishments: _Establishments(), wines: _Wines(), locate: () async => null);
    await c.load();
    c.setMedia(file, PostMediaType.photo);
    expect(c.canPublish, isFalse);
    c.selectEstablishment(c.state.establishments.single);
    expect(c.canPublish, isFalse);
    c.setRating(4);
    expect(c.canPublish, isFalse);
    c.setDescription('   ');
    expect(c.canPublish, isFalse);
    c.setWine('Château Margaux Millésime 2018', id: 'm');
    c.setDescription('  Top  ');
    expect(c.canPublish, isTrue);
    final post = await c.publish(uid: 'me', author: author);
    expect(storage.uploaded, ['posts/me/p-new.jpg']);
    expect(post!.id, 'p-new');
    expect(posts.created!.media.single.url, 'https://cdn/posts/me/p-new.jpg');
    expect(posts.created!.establishment.lat, 48.8656);
    expect(posts.created!.wineId, 'm');
    expect(posts.created!.description, 'Top');
    expect(posts.created!.rating, 4);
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
