import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart' show ButtonBack;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Widget host(Widget child) => ProviderScope(child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))));
const labels = WsProfileLabels(posts: 'Posts', wines: 'Vins', friends: 'Amis', followers: 'Abonnés', readMore: 'Lire plus…');
const anna = PublicProfile(id: 'a', firstname: 'Anna', lastname: 'Clark', city: 'Paris, France', bio: 'Passionnée', badgeXp: {'sommelier': 443}, postCount: 37, wineCount: 52, friendCount: 108, followerCount: 1324);

void main() {
  showBackTests();
  testWidgets('étendu : identité, 4 stats, bio, CTAs', (t) async {
    await t.pumpWidget(host(WsProfileExpanded(profile: anna, labels: labels, ctas: const Text('CTAS'))));
    expect(find.text('Anna Clark'), findsOneWidget);
    expect(find.text('Paris, France'), findsOneWidget);
    for (final s in ['37', '52', '108', '1324', 'Posts', 'Vins', 'Amis', 'Abonnés']) { expect(find.text(s), findsOneWidget); }
    expect(find.textContaining('Passionnée'), findsOneWidget);
    expect(find.text('CTAS'), findsOneWidget);
    expect(find.byType(WsMiniBadges), findsOneWidget);
  });
  testWidgets('étendu : « @pseudo » sous le nom, avant la ville ; absent si pas de pseudo', (t) async {
    await t.pumpWidget(host(WsProfileExpanded(profile: anna.copyWith(pseudo: 'Anna_Wine'), labels: labels, ctas: const SizedBox())));
    expect(find.text('@Anna_Wine'), findsOneWidget);
    expect(t.getTopLeft(find.text('@Anna_Wine')).dy, greaterThan(t.getTopLeft(find.text('Anna Clark')).dy));
    expect(t.getTopLeft(find.text('@Anna_Wine')).dy, lessThan(t.getTopLeft(find.text('Paris, France')).dy));
    await t.pumpWidget(host(WsProfileExpanded(profile: anna, labels: labels, ctas: const SizedBox())));
    expect(find.byKey(const ValueKey('profile-pseudo')), findsNothing);
  });
  testWidgets('bio et ville vides → masquées', (t) async {
    await t.pumpWidget(host(WsProfileExpanded(profile: const PublicProfile(id: 'a', firstname: 'A'), labels: labels, ctas: const SizedBox())));
    expect(find.byKey(const ValueKey('profile-bio')), findsNothing);
    expect(find.byKey(const ValueKey('profile-city')), findsNothing);
    expect(find.text('0'), findsNWidgets(4));
  });
  testWidgets('bioMaxLines null : bio rendue en entier, sans troncature (mesure offstage, I1 client)', (t) async {
    final longBio = List.filled(10, 'Une phrase assez longue pour dépasser quatre lignes.').join(' ');
    await t.pumpWidget(host(WsProfileExpanded(profile: PublicProfile(id: 'a', firstname: 'A', bio: longBio), labels: labels, ctas: const SizedBox(), bioMaxLines: null)));
    expect(find.text(longBio), findsOneWidget);
    expect(find.byType(WsExpandableText), findsNothing);
  });
  testWidgets('condensé : nom + sous-titre', (t) async {
    await t.pumpWidget(host(const WsProfileCondensed(profile: anna, subtitle: '37 posts · 108 amis')));
    expect(find.text('Anna Clark'), findsOneWidget);
    expect(find.text('37 posts · 108 amis'), findsOneWidget);
  });
  testWidgets('delegate : étendu en haut, condensé après scroll', (t) async {
    await t.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: CustomScrollView(slivers: [
      SliverPersistentHeader(pinned: true, delegate: WsProfileHeaderDelegate(
        title: 'Profil', topPadding: 0, expandedHeight: 300,
        expanded: const Text('EXPANDED'), condensed: const Text('CONDENSED'),
      )),
      SliverToBoxAdapter(child: SizedBox(height: 2000)),
    ])))));
    Opacity opacityOf(String text) => t.widget<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first);
    expect(opacityOf('EXPANDED').opacity, 1); expect(opacityOf('CONDENSED').opacity, 0); expect(find.text('Profil'), findsOneWidget);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await t.pumpAndSettle();
    expect(opacityOf('CONDENSED').opacity, 1); expect(opacityOf('EXPANDED').opacity, 0);
  });
  testWidgets('delegate : le bloc étendu n\'absorbe plus les taps une fois condensé (I1)', (t) async {
    await t.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: CustomScrollView(slivers: [
      SliverPersistentHeader(pinned: true, delegate: WsProfileHeaderDelegate(
        title: 'Profil', topPadding: 0, expandedHeight: 300,
        expanded: const Text('EXPANDED'), condensed: const Text('CONDENSED'),
      )),
      SliverToBoxAdapter(child: SizedBox(height: 2000)),
    ])))));
    IgnorePointer ignoringOf(String text) => t.widget<IgnorePointer>(find.ancestor(of: find.text(text), matching: find.byType(IgnorePointer)).first);
    expect(ignoringOf('EXPANDED').ignoring, isFalse);
    expect(ignoringOf('CONDENSED').ignoring, isTrue);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await t.pumpAndSettle();
    expect(ignoringOf('EXPANDED').ignoring, isTrue);
    expect(ignoringOf('CONDENSED').ignoring, isFalse);
  });
  testWidgets('WsProfileTopRow : cible tactile de l\'action réellement 40×40 malgré la ligne de 30 px (I4)', (t) async {
    await t.pumpWidget(host(WsProfileTopRow(title: 'Profil',
        action: IconButton(constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: const Icon(Icons.more_horiz), onPressed: () {}))));
    final size = t.getSize(find.byType(IconButton));
    expect(size, const Size(40, 40));
  });
  testWidgets('delegate : cible tactile de l\'action 40×40 dans le bloc étendu ET le bloc condensé (I4)', (t) async {
    // Les deux blocs (étendu/condensé) sont toujours construits (seuls opacity/IgnorePointer varient) : le
    // même `action` y est donc déjà layouté deux fois, sans avoir besoin de scroller pour l'exercer.
    await t.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: CustomScrollView(slivers: [
      SliverPersistentHeader(pinned: true, delegate: WsProfileHeaderDelegate(
        title: 'Profil', topPadding: 0, expandedHeight: 300,
        expanded: const Text('EXPANDED'), condensed: const Text('CONDENSED'),
        action: IconButton(constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: const Icon(Icons.more_horiz), onPressed: () {}),
      )),
      SliverToBoxAdapter(child: SizedBox(height: 2000)),
    ])))));
    final sizes = t.elementList(find.byType(IconButton)).map((e) => (e.renderObject! as RenderBox).size).toList();
    expect(sizes, hasLength(2));
    expect(sizes, everyElement(const Size(40, 40)));
  });
}

void showBackTests() {
  testWidgets('top row : showBack false masque la flèche retour, défaut inchangé', (t) async {
    await t.pumpWidget(host(const WsProfileTopRow(title: 'Profil')));
    expect(find.byType(ButtonBack), findsOneWidget);
    await t.pumpWidget(host(const WsProfileTopRow(title: 'Profil', showBack: false)));
    expect(find.byType(ButtonBack), findsNothing);
  });
  testWidgets('delegate : showBack false masque la flèche des deux états, défaut inchangé', (t) async {
    Widget page({required bool showBack}) => ProviderScope(child: MaterialApp(home: Scaffold(body: CustomScrollView(slivers: [
      SliverPersistentHeader(pinned: true, delegate: WsProfileHeaderDelegate(
        title: 'Profil', topPadding: 0, expandedHeight: 300, showBack: showBack,
        expanded: const Text('EXPANDED'), condensed: const Text('CONDENSED'),
      )),
    ]))));
    await t.pumpWidget(page(showBack: true));
    expect(find.byType(ButtonBack), findsNWidgets(2));
    await t.pumpWidget(page(showBack: false));
    expect(find.byType(ButtonBack), findsNothing);
  });
}
