import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const long =
    'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Phasellus rutrum pulvinar ultricies. '
    'Etiam nec tincidunt velit vitae, mollis ante. Sed do eiusmod tempor incididunt ut labore. '
    'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.';

PostModel post({double rating = 3, PostMediaType type = PostMediaType.photo}) => PostModel(
      id: 'p1', authorId: 'a',
      author: const PostAuthor(id: 'a', firstname: 'Anna', lastname: 'Clark'),
      establishment: const PostEstablishment(id: 'e', name: 'Le Barav', city: 'Paris'),
      media: [PostMedia(type: type, url: 'https://example.com/x.jpg')],
      rating: rating, description: long,
    );

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 300, child: child))));

void main() {
  testWidgets('établissement, ville, note, description tronquée, étoiles', (tester) async {
    await tester.pumpWidget(host(WsTastingCard(post: post(), readMoreLabel: 'Lire plus…')));
    expect(find.text('Le Barav'), findsOneWidget);
    expect(find.text('Paris'), findsOneWidget);
    expect(find.text('3/5'), findsOneWidget);
    expect(find.textContaining('Lire plus…'), findsOneWidget);
    expect(find.byType(WsStarRating), findsOneWidget);
  });

  testWidgets('avec un vin : le vin en titre, « lieu · ville » dessous', (tester) async {
    await tester.pumpWidget(host(WsTastingCard(post: post().copyWith(wineName: 'Crozes-Hermitage 2022'), readMoreLabel: 'Lire plus…')));
    expect(find.byKey(const ValueKey('tasting-title')), findsOneWidget);
    expect(find.text('Crozes-Hermitage 2022'), findsOneWidget);
    expect(find.text('Le Barav · Paris'), findsOneWidget);
  });

  testWidgets('onTap appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsTastingCard(post: post(), readMoreLabel: 'Lire plus…', onTap: () => called = true)));
    await tester.tap(find.text('Le Barav'));
    expect(called, true);
  });
}
