import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

PostModel review({double rating = 4, int? establishmentRating, String description = 'Cave incroyable, accueil au top. On reviendra !'}) => PostModel(
      id: 'p1', authorId: 'marc',
      author: const PostAuthor(id: 'marc', firstname: 'Marc', lastname: 'D.'),
      establishment: const PostEstablishment(id: 'e', name: 'Le Barav'),
      rating: rating, establishmentRating: establishmentRating, description: description,
    );

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 333, child: child))));

void main() {
  testWidgets('auteur, note sur 5, étoiles et texte de l\'avis', (tester) async {
    await tester.pumpWidget(host(WsReviewCard(post: review(), readMoreLabel: 'voir plus')));
    expect(find.text('Marc D.'), findsOneWidget);
    expect(find.text('4/5'), findsOneWidget);
    expect(find.text('Cave incroyable, accueil au top. On reviendra !'), findsOneWidget);
    expect(find.byType(WsStarRating), findsOneWidget);
  });

  testWidgets('la note d\'expérience prime sur celle de la dégustation', (tester) async {
    await tester.pumpWidget(host(WsReviewCard(post: review(rating: 1, establishmentRating: 5), readMoreLabel: 'voir plus')));
    expect(find.text('5/5'), findsOneWidget);
    expect(tester.widget<WsStarRating>(find.byType(WsStarRating)).value, 5.0);
    await tester.pumpWidget(host(WsReviewCard(post: review(rating: 1), readMoreLabel: 'voir plus')));
    expect(find.text('1/5'), findsOneWidget);
  });

  testWidgets('avis sans texte : pas de ligne de description', (tester) async {
    await tester.pumpWidget(host(WsReviewCard(post: review(description: ''), readMoreLabel: 'voir plus')));
    expect(find.text('Marc D.'), findsOneWidget);
    expect(find.text(''), findsNothing);
  });

  testWidgets('onAuthorTap appelé depuis le nom', (tester) async {
    var called = false;
    await tester.pumpWidget(host(WsReviewCard(post: review(), readMoreLabel: 'voir plus', onAuthorTap: () => called = true)));
    await tester.tap(find.text('Marc D.'));
    expect(called, true);
  });
}
