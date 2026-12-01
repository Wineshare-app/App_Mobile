import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare/models/article.dart';
import 'package:wineshare/provider/blog_provider.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/util/reconnect.dart';

void main() {
  test('au retour du réseau, l\'Explorer et le blog rechargent leurs listes', () async {
    var explore = 0, blog = 0;
    final c = ProviderContainer(overrides: [
      exploreDataProvider.overrideWith((ref) async {
        explore++;
        return const ExploreData(establishments: <EstablishmentModel>[], entries: [], catalog: {}, events: [], promotions: []);
      }),
      articlesProvider.overrideWith((ref) async {
        blog++;
        return const <Article>[];
      }),
    ]);
    addTearDown(c.dispose);
    c.listen(exploreDataProvider, (_, _) {});
    c.listen(articlesProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect((explore, blog), (1, 1));

    refreshOnReconnect(c);
    await Future<void>.delayed(Duration.zero);

    expect((explore, blog), (2, 2));
  });
}
