import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:iconsax/iconsax.dart';

PostModel post({PostMediaType type = PostMediaType.photo}) => PostModel(
      id: 'p1', authorId: 'a',
      author: const PostAuthor(id: 'a', firstname: 'Anna', lastname: 'Clark'),
      establishment: const PostEstablishment(id: 'e', name: 'Le Barav', city: 'Paris, France'),
      media: [PostMedia(type: type, url: 'https://example.com/x.jpg')],
      description: 'Courte.', likeCount: 18, replyCount: 10, shareCount: 1,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    );

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))));

Finder icon(String asset) => find.byKey(ValueKey(asset));

void main() {
  testWidgets('en-tête, compteurs, horodatage, callbacks', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(host(WsPostCard(
      post: post(), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre",
      onLike: () => calls.add('like'), onComment: () => calls.add('comment'), onShare: () => calls.add('share'),
      onGo: () => calls.add('go'), onMore: () => calls.add('more'), onMediaTap: () => calls.add('media'),
    )));
    expect(find.text('Anna Clark'), findsOneWidget);
    expect(find.text('Le Barav'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('Il y a 2h'), findsOneWidget);
    expect(icon(WsIcons.heart), findsOneWidget);
    expect(icon(WsIcons.heartFilled), findsNothing);
    await tester.tap(icon(WsIcons.heart));
    // « S'y rendre » : l'icône seule (libellé porté par l'accessibilité), calée à droite, sans le mot.
    expect(find.text("S'y rendre"), findsNothing);
    await tester.tap(icon(WsIcons.go));
    await tester.tap(icon(WsIcons.more));
    expect(calls, ['like', 'go', 'more']);
    // Partage : l'icône seule, plus de compteur (le post de test a shareCount 1).
    expect(icon(WsIcons.share), findsOneWidget);
    expect(find.text('1'), findsNothing);
  });

  testWidgets('vin dégusté affiché ; lieu masqué quand il est vide', (tester) async {
    final base = post();
    await tester.pumpWidget(host(WsPostCard(post: base.copyWith(wineName: ' Château Margaux 2018 '), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre")));
    expect(find.text('Château Margaux 2018'), findsOneWidget);
    await tester.pumpWidget(host(WsPostCard(post: base.copyWith(establishment: const PostEstablishment(id: '', name: '')), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre")));
    expect(find.text('Le Barav'), findsNothing);
    expect(find.text('Paris'), findsNothing);
  });

  testWidgets('à la maison : texte simple, seul le caviste d\'achat est cliquable', (tester) async {
    var bought = 0, place = 0;
    final home = post().copyWith(atHome: true, establishment: const PostEstablishment(id: '', name: ''), boughtAt: const PostEstablishment(id: 'cave1', name: 'Cave des Abbesses'));
    await tester.pumpWidget(host(WsPostCard(post: home, liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre", onBoughtAtTap: () => bought++, onEstablishmentTap: () => place++)));
    expect(find.textContaining('🏠 À la maison', findRichText: true), findsOneWidget);
    expect(find.text('Cave des Abbesses'), findsOneWidget);
    await tester.tap(find.text('Cave des Abbesses'));
    expect(bought, 1);
    expect(place, 0);
    // Sans caviste : « À la maison » seul.
    await tester.pumpWidget(host(WsPostCard(post: home.copyWith(boughtAt: null), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre")));
    expect(find.textContaining('Bouteille achetée', findRichText: true), findsNothing);
  });

  testWidgets('sans onMore (ex. mon propre post) : pas d\'icône « ⋯ »', (tester) async {
    await tester.pumpWidget(host(WsPostCard(post: post(), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre")));
    expect(icon(WsIcons.more), findsNothing);
  });

  testWidgets('« ⋯ » : zone tactile 44 x 44, icône 24', (tester) async {
    // Thème Material 2 comme l'app (ws_theme.dart) : en Material 3 l'IconButton s'élargit seul à 48.
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: Scaffold(body: SingleChildScrollView(child: WsPostCard(post: post(), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre", onMore: () {}))),
      ),
    ));
    final zone = tester.getSize(find.ancestor(of: icon(WsIcons.more), matching: find.byType(IconButton)));
    expect(zone.width, greaterThanOrEqualTo(44));
    expect(zone.height, greaterThanOrEqualTo(44));
    expect(tester.getSize(icon(WsIcons.more)), const Size(24, 24));
  });

  testWidgets('liké : cœur plein ; vidéo : bouton play', (tester) async {
    await tester.pumpWidget(host(WsPostCard(post: post(type: PostMediaType.video), liked: true, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre")));
    expect(icon(WsIcons.heartFilled), findsOneWidget);
    expect(icon(WsIcons.heart), findsNothing);
    expect(find.byIcon(Iconsax.play5), findsOneWidget);
  });

  testWidgets('onAuthorTap : tap sur le nom et sur l\'avatar', (tester) async {
    var count = 0;
    await tester.pumpWidget(host(WsPostCard(
      post: post(), liked: false, readMoreLabel: 'Lire plus…', goLabel: "S'y rendre",
      onAuthorTap: () => count++,
    )));
    await tester.tap(find.text('Anna Clark'));
    await tester.tap(find.byType(WsAvatar));
    expect(count, 2);
  });

  test('les neuf icônes embarquées (exports Figma) sont présentes et se décodent', () async {
    for (final asset in WsIcons.all) {
      final data = await rootBundle.load('packages/commun/$asset');
      expect(data.lengthInBytes, greaterThan(0), reason: asset);
      await vg.loadPicture(SvgBytesLoader(data.buffer.asUint8List()), null);
    }
    expect(WsIcons.all.toSet().length, 9);
  });
}
