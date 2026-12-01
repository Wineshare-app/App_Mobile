import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare/util/article_html.dart';

/// Article du blog (`articles/{id}`, écrit par le seed ou la console ; spec blog § 2.1).
/// Vit dans le client : commun, qui porte les autres modèles, est gelé.
@immutable
class Article {
  final String id;
  final String title;
  /// Libellé libre (« Conseils », « Régions ») ; vide = pas de pastille.
  final String category;
  final String excerpt;
  /// HTML simple (`p`, `br`, `b`, `strong`), rendu par `articleSpans`.
  final String body;
  final String? image;
  final String author;
  final String? authorImage;
  final DateTime publishedAt;
  final int readingMinutes;
  /// Étiquettes de filtre (`tags`, facultatif) ; vide si absent ou mal typé.
  final List<String> tags;

  const Article({
    required this.id,
    required this.title,
    required this.category,
    required this.excerpt,
    required this.body,
    this.image,
    required this.author,
    this.authorImage,
    required this.publishedAt,
    required this.readingMinutes,
    this.tags = const [],
  });

  /// Valeurs du filtre du blog : les `tags`, sinon la seule `category` (rien si elle est vide).
  List<String> get filterValues => tags.isNotEmpty ? tags : [if (category.isNotEmpty) category];

  /// `null` = document illisible (sans titre ou sans date de publication), écarté de la liste.
  static Article? fromMap(String id, Map<String, dynamic> d) {
    String str(Object? v) => v is String ? v.trim() : '';
    String? url(Object? v) => str(v).isEmpty ? null : str(v);
    final title = str(d['title']);
    final publishedAt = d['publishedAt'];
    if (title.isEmpty || publishedAt is! Timestamp) return null;
    final body = d['body'] is String ? d['body'] as String : '';
    final minutes = d['readingMinutes'];
    final rawTags = d['tags'];
    return Article(
      id: id,
      title: title,
      category: str(d['category']),
      excerpt: str(d['excerpt']),
      body: body,
      image: url(d['image']),
      author: str(d['author']),
      authorImage: url(d['authorImage']),
      publishedAt: publishedAt.toDate(),
      tags: [if (rawTags is List) for (final t in rawTags) if (str(t) case final tag when tag.isNotEmpty) tag],
      // Saisie console : ni « 0 min » (fraction < 1) ni exception (Infinity → .round() lève).
      readingMinutes: minutes is num && minutes.isFinite && minutes >= 1 ? minutes.round() : estimateReadingMinutes(body),
    );
  }
}
