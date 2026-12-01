import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/view/page/home/home_page.dart';

void main() {
  testWidgets('« + » flottant : disque de 40 dans une zone tactile d\'au moins 44 x 44, glyphe de 24', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)), // exige GetIt sinon
feedControllerProvider.overrideWith((ref) => FeedController(PostRepository(FakeFirebaseFirestore())))],
      child: const MaterialApp(home: HomePage()),
    ));
    await tester.pump();

    final touch = tester.getSize(find.byKey(const Key('home-fab-touch')));
    expect(touch.width, greaterThanOrEqualTo(44));
    expect(touch.height, greaterThanOrEqualTo(44));
    final disc = tester.getSize(find.byKey(const Key('home-fab-disc')));
    expect(disc, const Size(40, 40));
    expect(tester.widget<Icon>(find.descendant(of: find.byType(FloatingActionButton), matching: find.byType(Icon))).size, 24);
  });
}
