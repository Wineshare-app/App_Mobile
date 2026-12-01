import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iconsax/iconsax.dart';

PostModel post({double rating = 3, PostMediaType type = PostMediaType.photo}) => PostModel(
      id: 'p1', authorId: 'a',
      author: const PostAuthor(id: 'a', firstname: 'Anna', lastname: 'Clark'),
      establishment: const PostEstablishment(id: 'e', name: 'Le Barav', city: 'Paris'),
      media: [PostMedia(type: type, url: 'https://example.com/x.jpg')],
      rating: rating,
    );

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: child)));

void main() {
  testWidgets('photo : pas d\'icône play', (tester) async {
    await tester.pumpWidget(host(WsPostTile(post: post())));
    expect(find.byIcon(Iconsax.play5), findsNothing);
  });

  testWidgets('vidéo : icône play', (tester) async {
    await tester.pumpWidget(host(WsPostTile(post: post(type: PostMediaType.video))));
    expect(find.byIcon(Iconsax.play5), findsOneWidget);
  });

  testWidgets('onTap appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsPostTile(post: post(), onTap: () => called = true)));
    await tester.tap(find.byType(WsPostTile));
    expect(called, true);
  });
}
