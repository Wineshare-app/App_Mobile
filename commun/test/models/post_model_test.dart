import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PostModel.fromJson tolère les compteurs en double et les champs absents', () {
    final post = PostModel.fromJson({
      'id': 'p1', 'authorId': 'u1',
      'author': {'id': 'u1', 'firstname': 'Anna', 'lastname': 'Clark', 'email': 'ignored@x.y'},
      'establishment': {'id': 'e1', 'name': 'Le Barav', 'city': 'Paris, France', 'lat': 48.8, 'lng': 2.3},
      'media': [{'type': 'video', 'url': 'v.mp4', 'thumbnailUrl': 't.jpg'}],
      'likeCount': 18.0, 'replyCount': 10,
    });
    expect(post.author.displayName, 'Anna Clark');
    expect(post.likeCount, 18);
    expect(post.shareCount, 0);
    expect(post.media.single.type, PostMediaType.video);
    expect(post.media.single.previewUrl, 't.jpg');
    expect(post.status, 'published');
  });

  group('PostMedia.hlsUrl (vidéo Mux)', () {
    const direct = 'https://firebasestorage.googleapis.com/v0/b/b/o/posts%2Fu%2Fp.mp4?alt=media&token=t';
    const hls = 'https://stream.mux.com/PlayBack123.m3u8';
    PostMedia video(Map<String, Object?> extra) => PostMedia.fromJson({'type': 'video', 'url': direct, 'thumbnailUrl': 't.jpg', ...extra});

    test('le flux HLS passe avant le fichier d\'origine, qui reste le repli', () {
      final m = video({'hlsUrl': hls, 'muxStatus': 'ready', 'playbackId': 'PlayBack123', 'muxAssetId': 'a1'});
      expect(m.hlsUrl, hls);
      expect(m.videoSources, [hls, direct]);
    });

    test('sans hlsUrl (posts existants, seed, vidéo pas encore prête) : lecture directe comme avant', () {
      expect(video({}).hlsUrl, isNull);
      expect(video({}).videoSources, [direct]);
      expect(video({'muxStatus': 'processing'}).videoSources, [direct]);
      expect(video({'muxStatus': 'error'}).videoSources, [direct]);
    });

    test('seul un flux https de stream.mux.com est suivi : un hlsUrl écrit par un client à la création est ignoré', () {
      for (final bad in [
        'https://evil.example/x.m3u8',
        'http://stream.mux.com/PlayBack123.m3u8',
        'https://stream.mux.com.evil.example/PlayBack123.m3u8',
        'https://evil.example@stream.mux.com.evil.example/x.m3u8',
        'file:///etc/passwd',
        'pas une url',
        '',
      ]) {
        expect(video({'hlsUrl': bad}).videoSources, [direct], reason: bad);
      }
    });

    test('un client n\'écrit jamais de flux : hlsUrl part à null à la création et l\'aller-retour JSON le conserve', () {
      final json = PostMedia(type: PostMediaType.video, url: direct, thumbnailUrl: 't.jpg').toJson();
      expect(json['hlsUrl'], isNull);
      expect(json['url'], direct);
      expect(PostMedia.fromJson(video({'hlsUrl': hls}).toJson()).hlsUrl, hls);
    });
  });

  test('CommentModel.replyTo lit metadata.replyTo', () {
    final c = CommentModel.fromJson({'sender': {'id': 'u2', 'firstname': 'David', 'lastname': 'Lee'}, 'commentary': 'ok', 'metadata': {'replyTo': {'commentId': 'c1', 'name': 'Anna Clark'}}});
    expect(c.isReply, isTrue);
    expect(c.replyTo!.name, 'Anna Clark');
    expect(CommentModel.fromJson({'sender': {'id': 'u2'}, 'note': 4}).note, 4);
  });

  group('PostModel.establishmentRating', () {
    Map<String, Object?> json(Map<String, Object?> extra) => {
          'id': 'p1', 'authorId': 'u1', 'rating': 2,
          'author': {'id': 'u1', 'firstname': 'A', 'lastname': 'B'},
          'establishment': {'id': 'e1', 'name': 'Le Barav'},
          ...extra,
        };

    test('absent : null et reviewRating retombe sur rating', () {
      final post = PostModel.fromJson(json({}));
      expect(post.establishmentRating, isNull);
      expect(post.reviewRating, 2.0);
    });

    test('4 : reviewRating == 4.0', () {
      final post = PostModel.fromJson(json({'establishmentRating': 4}));
      expect(post.establishmentRating, 4);
      expect(post.reviewRating, 4.0);
      expect(post.toJson()['establishmentRating'], 4);
    });

    test('valeurs illisibles ignorées sans exception', () {
      for (final v in <Object?>[0, 6, 3.5, 'x', null]) {
        final post = PostModel.fromJson(json({'establishmentRating': v}));
        expect(post.establishmentRating, isNull, reason: '$v');
        expect(post.reviewRating, 2.0);
      }
    });
  });
}
