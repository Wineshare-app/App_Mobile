import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/models/article.dart';
import 'package:wineshare/provider/blog_provider.dart';
import 'package:wineshare/util/article_html.dart';
import 'package:wineshare/util/blog_labels.dart';

const _base = TextStyle(fontSize: 14);
const _strong = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);

List<TextSpan> _spans(String html) => articleSpans(html, base: _base, strong: _strong);
List<String?> _texts(List<TextSpan> spans) => [for (final s in spans) s.text];

Map<String, dynamic> _doc({Object? title = 'Titre', Object? publishedAt, Object? image, Object? readingMinutes = 5, Object? tags, String body = '<p>Corps</p>'}) => {
      'title': title,
      'category': 'Conseils',
      'excerpt': 'Chapeau',
      'body': body,
      'author': 'Rédaction WineShare',
      'image': image,
      'readingMinutes': readingMinutes,
      if (tags != null) 'tags': tags,
      'publishedAt': publishedAt ?? Timestamp.fromDate(DateTime(2026, 6, 12, 9)),
    };

void main() {
  group('articleSpans', () {
    test('paragraphes séparés par une ligne vide, gras au style strong', () {
      final spans = _spans('<p>a <b>b</b></p><p>c</p>');
      expect(_texts(spans), ['a ', 'b', '\n\n', 'c']);
      expect(spans[0].style, _base);
      expect(spans[1].style, _strong);
      expect(spans[3].style, _base);
    });

    test('strong vaut b', () {
      expect(_spans('<p><strong>x</strong></p>').single.style, _strong);
    });

    test('entités décodées, espace insécable conservé', () {
      expect(_texts(_spans('<p>vin &amp; mets&nbsp;: oui</p>')), ['vin & mets : oui']);
    });

    test('blancs du source réduits et bords de paragraphe rognés', () {
      expect(_texts(_spans('<p>\n   un\n\t  deux  </p>\n\n<p> trois</p>')), ['un deux', '\n\n', 'trois']);
    });

    test('texte nu = un paragraphe ; br = retour à la ligne', () {
      expect(_texts(_spans('Bonjour')), ['Bonjour']);
      expect(_texts(_spans('<p>a<br>b</p>')), ['a', '\n', 'b']);
    });

    test('balise inconnue : texte conservé au style de base', () {
      final spans = _spans('<p><em>x</em> <a href="https://a.b">y</a></p>');
      expect(_texts(spans), ['x', ' ', 'y']);
      expect(spans.every((s) => s.style == _base), isTrue);
    });
  });

  group('truncateSpans', () {
    final spans = _spans('<p>abc <b>def</b></p><p>ghi</p>'); // « abc », « def », « \n\n », « ghi »

    test('coupe au milieu d\'un span', () {
      final cut = truncateSpans(spans, 6);
      expect(_texts(cut), ['abc ', 'de']);
      expect(cut.last.style, _strong);
    });

    test('coupe entre deux spans', () {
      expect(_texts(truncateSpans(spans, 4)), ['abc']);
    });

    test('la ligne vide finale est retirée', () {
      expect(_texts(truncateSpans(spans, 9)), ['abc ', 'def']);
    });

    test('jamais au milieu d\'un graphème (paire de substitution, accent combinant, emoji composé)', () {
      List<String?> cut(String text, int n) => _texts(truncateSpans([TextSpan(text: text, style: _base)], n));
      expect(cut('a🍷b', 2), ['a']); // 🍷 = 2 unités UTF-16 : la coupe à 2 le scinderait
      expect(cut('a🍷b', 3), ['a🍷']);
      expect(cut('ae\u0301z', 2), ['a']); // é décomposé
      expect(cut('a👨‍👩‍👧z', 4), ['a']);
    });

    test('limite au-delà du total : inchangé', () {
      expect(_texts(truncateSpans(spans, 100)), _texts(spans));
    });
  });

  test('estimateReadingMinutes : 1 minute au moins, 200 mots par minute', () {
    expect(estimateReadingMinutes(''), 1);
    expect(estimateReadingMinutes('<p>${List.filled(450, 'mot').join(' ')}</p>'), 3);
  });

  group('Article.fromMap', () {
    test('document complet', () {
      final a = Article.fromMap('lire', _doc(image: 'https://img'))!;
      expect(a.id, 'lire');
      expect(a.title, 'Titre');
      expect(a.category, 'Conseils');
      expect(a.excerpt, 'Chapeau');
      expect(a.body, '<p>Corps</p>');
      expect(a.author, 'Rédaction WineShare');
      expect(a.image, 'https://img');
      expect(a.authorImage, isNull);
      expect(a.readingMinutes, 5);
      expect(a.publishedAt, DateTime(2026, 6, 12, 9));
    });

    test('sans titre ou sans date : ignoré', () {
      expect(Article.fromMap('x', _doc(title: '')), isNull);
      expect(Article.fromMap('x', _doc()..remove('publishedAt')), isNull);
      expect(Article.fromMap('x', _doc(publishedAt: 'hier')), isNull);
    });

    test('image vide = pas d\'image', () {
      expect(Article.fromMap('x', _doc(image: ''))!.image, isNull);
    });

    test('temps de lecture absent, nul, < 1 ou infini : estimé sur le corps', () {
      final long = '<p>${List.filled(450, 'mot').join(' ')}</p>'; // 450 mots → 3 min
      for (final v in [null, 0, 0.3, double.infinity]) {
        expect(Article.fromMap('x', _doc(readingMinutes: v, body: long))!.readingMinutes, 3, reason: '$v');
      }
      expect(Article.fromMap('x', _doc(readingMinutes: 1.4, body: long))!.readingMinutes, 1);
    });
  });

  group('Article.tags et filterValues', () {
    test('tags lus ; champ absent, nul ou mal typé : liste vide', () {
      expect(Article.fromMap('x', _doc(tags: ['Bio', 'Loire']))!.tags, ['Bio', 'Loire']);
      for (final v in [null, 'Bio', 42, {'a': 1}]) {
        expect(Article.fromMap('x', _doc(tags: v))!.tags, isEmpty, reason: '$v');
      }
    });

    test('éléments qui ne sont pas des chaînes non vides ignorés', () {
      expect(Article.fromMap('x', _doc(tags: ['Bio', 3, null, '', '  ', 'Loire']))!.tags, ['Bio', 'Loire']);
    });

    test('valeurs de filtre : les tags s\'il y en a, sinon la catégorie seule', () {
      expect(Article.fromMap('x', _doc(tags: ['Bio', 'Loire']))!.filterValues, ['Bio', 'Loire']);
      expect(Article.fromMap('x', _doc())!.filterValues, ['Conseils']);
      expect(Article.fromMap('x', _doc(tags: [1, '']))!.filterValues, ['Conseils']);
    });

    test('ni tags ni catégorie : aucune valeur de filtre', () {
      expect(Article.fromMap('x', {..._doc(), 'category': ''})!.filterValues, isEmpty);
    });
  });

  test('BlogLabels.date : année affichée seulement si elle diffère', () {
    final now = DateTime(2026, 9, 24);
    expect(BlogLabels.date(DateTime(2026, 6, 12), now: now), '12 date.month-index.6');
    expect(BlogLabels.date(DateTime(2025, 3, 3), now: now), '3 date.month-index.3 2025');
  });

  test('ArticleReader : publiés seulement, du plus récent au plus ancien, documents illisibles écartés', () async {
    final db = FakeFirebaseFirestore();
    final col = db.collection(FsCollections.articles);
    await col.doc('ancien').set(_doc(publishedAt: Timestamp.fromDate(DateTime(2026, 6, 8))));
    await col.doc('recent').set(_doc(publishedAt: Timestamp.fromDate(DateTime(2026, 6, 12))));
    await col.doc('futur').set(_doc(publishedAt: Timestamp.fromDate(DateTime.now().add(const Duration(days: 3)))));
    await col.doc('sans-titre').set(_doc(title: '', publishedAt: Timestamp.fromDate(DateTime(2026, 6, 10))));

    final articles = await ArticleReader(db).fetchPublished();
    expect([for (final a in articles) a.id], ['recent', 'ancien']);
  });
}
