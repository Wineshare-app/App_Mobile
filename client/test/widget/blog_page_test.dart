import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/blog_provider.dart';
import 'package:wineshare/view/page/blog/article_page.dart';
import 'package:wineshare/view/page/blog/blog_page.dart';

/// Articles SANS image : aucune requête réseau pendant les tests.
Future<void> _article(FakeFirebaseFirestore db, String id, {required DateTime publishedAt, String category = 'Conseils', List<String>? tags, String body = '<p>Court.</p>'}) =>
    db.collection(FsCollections.articles).doc(id).set({
      'title': 'Titre $id',
      'category': category,
      'excerpt': 'Chapeau $id',
      'body': body,
      'author': 'Rédaction WineShare',
      'readingMinutes': 5,
      if (tags != null) 'tags': tags,
      'publishedAt': Timestamp.fromDate(publishedAt),
    });

Future<void> _pump(WidgetTester tester, FakeFirebaseFirestore db, Widget page, {double width = 400}) async {
  tester.view.physicalSize = Size(width, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [articleReaderProvider.overrideWithValue(ArticleReader(db))],
    child: MaterialApp(home: page),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

/// Trois longs paragraphes : bien plus que les 8 lignes du repli. « FIN » marque la toute fin.
final _longBody = [
  '<p>Repérez l\'<b>appellation</b> ${List.filled(40, 'mot').join(' ')}</p>',
  '<p>${List.filled(40, 'suite').join(' ')}</p>',
  '<p>${List.filled(40, 'encore').join(' ')} FIN</p>',
].join();

/// Un span feuille de [root] contient [text] en gras vert (spec § 3.3).
bool _hasBold(InlineSpan root, String text) {
  var found = false;
  root.visitChildren((s) {
    if (s is TextSpan && (s.text ?? '').contains(text) && s.style?.fontWeight == FontWeight.w700 && s.style?.color == WsColor.primaryFeed) found = true;
    return !found;
  });
  return found;
}

/// UTF-16 mal formé : moitié de paire de substitution isolée.
bool _hasLoneSurrogate(String s) {
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 0xD800 && c <= 0xDBFF) {
      if (i + 1 >= s.length || s.codeUnitAt(i + 1) < 0xDC00 || s.codeUnitAt(i + 1) > 0xDFFF) return true;
      i++;
    } else if (c >= 0xDC00 && c <= 0xDFFF) {
      return true;
    }
  }
  return false;
}

Finder _card(String id) => find.byKey(ValueKey('article-card-$id'));

Finder _chipIn(String id) => find.descendant(
      of: _card(id),
      matching: find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).color == WsColor.playBg),
    );

void main() {
  group('BlogPage (p-029)', () {
    testWidgets('une carte par article publié, du plus récent au plus ancien', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'ancien', publishedAt: DateTime(2026, 6, 2));
      await _article(db, 'recent', publishedAt: DateTime(2026, 6, 12), category: 'Régions');
      await _article(db, 'milieu', publishedAt: DateTime(2026, 6, 8), category: '');
      await _article(db, 'futur', publishedAt: DateTime.now().add(const Duration(days: 3)));
      await _pump(tester, db, const BlogPage());

      expect(_card('futur'), findsNothing);
      final tops = [for (final id in ['recent', 'milieu', 'ancien']) tester.getTopLeft(_card(id)).dy];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.text('Titre recent'), findsOneWidget);
      expect(find.text('Chapeau recent'), findsOneWidget);
      expect(find.descendant(of: _card('recent'), matching: find.text('Régions')), findsOneWidget);
      // En test, .tr() renvoie la clé.
      expect(find.textContaining('app.blog.reading-time'), findsNWidgets(3));
    });

    testWidgets('pas de pastille quand la catégorie est vide', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'avec', publishedAt: DateTime(2026, 6, 12));
      await _article(db, 'sans', publishedAt: DateTime(2026, 6, 8), category: '');
      await _pump(tester, db, const BlogPage());

      expect(_chipIn('avec'), findsOneWidget);
      expect(_chipIn('sans'), findsNothing);
    });

    Finder chip(String label) => find.widgetWithText(WsChip, label);

    Future<FakeFirebaseFirestore> filterDb() async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'a', publishedAt: DateTime(2026, 6, 12), category: 'Conseils', tags: ['Vins', 'Bio']);
      await _article(db, 'b', publishedAt: DateTime(2026, 6, 10), category: 'Régions');
      await _article(db, 'c', publishedAt: DateTime(2026, 6, 8), category: 'Conseils');
      return db;
    }

    testWidgets('rangée de filtres : « Tous » puis les valeurs distinctes par ordre alphabétique', (tester) async {
      await _pump(tester, await filterDb(), const BlogPage(), width: 1000);
      final labels = [for (final w in tester.widgetList<WsChip>(find.byType(WsChip))) w.label];
      expect(labels, ['app.blog.all', 'Bio', 'Conseils', 'Régions', 'Vins']);
      expect(tester.widget<WsChip>(chip('app.blog.all')).selected, isTrue);
      for (final id in ['a', 'b', 'c']) {
        expect(_card(id), findsOneWidget);
      }
    });

    testWidgets('tri des pastilles sans casse ni accents', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'a', publishedAt: DateTime(2026, 6, 12), tags: ['Zeta', 'Éclat', 'bio']);
      await _pump(tester, db, const BlogPage(), width: 1000);
      final labels = [for (final w in tester.widgetList<WsChip>(find.byType(WsChip))) w.label];
      expect(labels, ['app.blog.all', 'bio', 'Éclat', 'Zeta']);
    });

    testWidgets('la rangée de pastilles est fixe au-dessus de la liste, comme aux évènements', (tester) async {
      await _pump(tester, await filterDb(), const BlogPage(), width: 1000);
      expect(find.ancestor(of: chip('Bio'), matching: find.byType(RefreshIndicator)), findsNothing);
    });

    testWidgets('un filtre ne garde que les articles qui le portent (tags, sinon catégorie)', (tester) async {
      await _pump(tester, await filterDb(), const BlogPage(), width: 1000);
      await tester.tap(chip('Bio'));
      await tester.pump();
      expect(_card('a'), findsOneWidget);
      expect(_card('b'), findsNothing);
      expect(_card('c'), findsNothing);
      expect(tester.widget<WsChip>(chip('Bio')).selected, isTrue);
      // « a » a des tags : sa catégorie « Conseils » ne compte plus ; « c » la porte.
      await tester.tap(chip('Conseils'));
      await tester.pump();
      expect(_card('a'), findsNothing);
      expect(_card('c'), findsOneWidget);
    });

    testWidgets('retaper la pastille active ou « Tous » revient à tous les articles', (tester) async {
      await _pump(tester, await filterDb(), const BlogPage(), width: 1000);
      await tester.tap(chip('Régions'));
      await tester.pump();
      expect(_card('c'), findsNothing);
      await tester.tap(chip('Régions'));
      await tester.pump();
      expect(_card('c'), findsOneWidget);
      expect(tester.widget<WsChip>(chip('app.blog.all')).selected, isTrue);

      await tester.tap(chip('Régions'));
      await tester.pump();
      await tester.tap(chip('app.blog.all'));
      await tester.pump();
      expect(_card('a'), findsOneWidget);
      expect(_card('b'), findsOneWidget);
    });

    testWidgets('filtre actif disparu après rechargement : retour à « Tous »', (tester) async {
      final db = await filterDb();
      await _pump(tester, db, const BlogPage(), width: 1000);
      await tester.tap(chip('Régions'));
      await tester.pump();
      await db.collection(FsCollections.articles).doc('b').delete();
      final container = ProviderScope.containerOf(tester.element(find.byType(BlogPage)));
      container.invalidate(articlesProvider);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(chip('Régions'), findsNothing);
      expect(tester.widget<WsChip>(chip('app.blog.all')).selected, isTrue);
      expect(_card('a'), findsOneWidget);
      expect(_card('c'), findsOneWidget);
    });

    testWidgets('valeur disparue puis revenue : la sélection ne se réactive pas', (tester) async {
      final db = await filterDb();
      await _pump(tester, db, const BlogPage(), width: 1000);
      final container = ProviderScope.containerOf(tester.element(find.byType(BlogPage)));
      Future<void> reload() async {
        container.invalidate(articlesProvider);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump();
      }

      await tester.tap(chip('Régions'));
      await tester.pump();
      await db.collection(FsCollections.articles).doc('b').delete();
      await reload();
      await _article(db, 'b', publishedAt: DateTime(2026, 6, 10), category: 'Régions');
      await reload();
      expect(chip('Régions'), findsOneWidget);
      expect(tester.widget<WsChip>(chip('Régions')).selected, isFalse);
      expect(tester.widget<WsChip>(chip('app.blog.all')).selected, isTrue);
      expect(_card('a'), findsOneWidget);
    });

    testWidgets('moins de deux valeurs distinctes : pas de rangée', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'a', publishedAt: DateTime(2026, 6, 12));
      await _article(db, 'b', publishedAt: DateTime(2026, 6, 8));
      await _pump(tester, db, const BlogPage());
      expect(find.byType(WsChip), findsNothing);
      expect(_card('a'), findsOneWidget);
    });

    testWidgets('aucun article : état vide', (tester) async {
      await _pump(tester, FakeFirebaseFirestore(), const BlogPage());
      expect(find.text('app.blog.empty-title'), findsOneWidget);
      // Hors ligne, `get()` renvoie le cache vide : l'état vide doit offrir une sortie.
      expect(find.text('app.feed.retry'), findsOneWidget);
    });
  });

  group('ArticlePage (p-030)', () {
    testWidgets('chip, titre, auteur, gras vert, partage ; repli puis dépli du corps', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'lire', publishedAt: DateTime(2026, 6, 12), body: _longBody);
      await _pump(tester, db, const ArticlePage(id: 'lire'));

      expect(find.widgetWithText(WsChip, 'Conseils'), findsOneWidget);
      expect(find.text('Titre lire'), findsWidgets); // titre + titre condensé de l'en-tête
      expect(find.textContaining('Rédaction WineShare'), findsOneWidget);
      expect(find.byKey(const ValueKey(WsIcons.heroShare)), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is RichText && _hasBold(w.text, 'appellation')), findsOneWidget);

      final readMore = find.textContaining('app.blog.read-more', findRichText: true);
      expect(readMore, findsOneWidget);
      expect(find.textContaining('FIN', findRichText: true), findsNothing);

      await tester.tap(readMore);
      await tester.pump();
      expect(readMore, findsNothing);
      expect(find.textContaining('FIN', findRichText: true), findsOneWidget);
    });

    // `getPositionForOffset` renvoie la limite de glyphe la PLUS PROCHE : selon la largeur, le texte
    // coupé dépassait d'un demi-glyphe et le lien passait sur une 9ᵉ ligne (revue du 24/09).
    testWidgets('repli : exactement 8 lignes, lien compris, quelle que soit la largeur', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'lire', publishedAt: DateTime(2026, 6, 12), body: _longBody);
      const line = 14 * 1.5;
      for (final width in [392.0, 396.0, 400.0, 408.0, 414.0, 422.0, 426.0]) {
        await _pump(tester, db, const ArticlePage(id: 'lire'), width: width);
        final height = tester.getSize(find.textContaining('app.blog.read-more', findRichText: true)).height;
        expect(height, closeTo(8 * line, 1), reason: 'largeur $width');
      }
    });

    // Reculer d'une unité UTF-16 pouvait scinder un emoji : UTF-16 mal formé, segment remplacé
    // par « � » et FlutterError (re-revue du 24/09, 14 largeurs sur 61).
    testWidgets('repli d\'un corps à emoji : aucune erreur, 8 lignes, de 380 à 440 px', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'emoji', publishedAt: DateTime(2026, 6, 12), body: '<p>${List.filled(300, 'a🍷').join(' ')}</p>');
      for (var width = 380.0; width <= 440; width++) {
        await _pump(tester, db, const ArticlePage(id: 'emoji'), width: width);
        expect(tester.takeException(), isNull, reason: 'largeur $width');
        final folded = find.textContaining('app.blog.read-more', findRichText: true);
        final plain = tester.widget<RichText>(folded).text.toPlainText();
        expect(_hasLoneSurrogate(plain) || plain.contains('\uFFFD'), isFalse, reason: 'largeur $width : $plain');
        expect(tester.getSize(folded).height, closeTo(8 * 14 * 1.5, 1), reason: 'largeur $width');
      }
    });

    testWidgets('corps court : ni repli ni lien', (tester) async {
      final db = FakeFirebaseFirestore();
      await _article(db, 'court', publishedAt: DateTime(2026, 6, 8));
      await _pump(tester, db, const ArticlePage(id: 'court'));

      expect(find.textContaining('Court.', findRichText: true), findsOneWidget);
      expect(find.textContaining('app.blog.read-more', findRichText: true), findsNothing);
    });

    testWidgets('id inconnu : article indisponible', (tester) async {
      await _pump(tester, FakeFirebaseFirestore(), const ArticlePage(id: 'absent'));
      expect(find.text('app.blog.unavailable-title'), findsOneWidget);
    });
  });
}
