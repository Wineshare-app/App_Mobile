import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/models/article.dart';

/// Les 50 derniers articles publiés, en une lecture.
const int kBlogArticleLimit = 50;

class ArticleReader {
  final FirebaseFirestore _db;
  ArticleReader([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Articles publiés, du plus récent au plus ancien. Une date future cache l'article jusqu'à
  /// cette date (publication programmée). Filtre et tri sur le même champ : index automatique.
  Future<List<Article>> fetchPublished() async {
    final snap = await _db
        .collection(FsCollections.articles)
        .where('publishedAt', isLessThanOrEqualTo: Timestamp.now())
        .orderBy('publishedAt', descending: true)
        .limit(kBlogArticleLimit)
        .get();
    return [
      for (final d in snap.docs)
        if (Article.fromMap(d.id, d.data()) case final a?) a,
    ];
  }
}

final articleReaderProvider = Provider((_) => ArticleReader());

final articlesProvider = FutureProvider.autoDispose<List<Article>>((ref) => ref.watch(articleReaderProvider).fetchPublished());
