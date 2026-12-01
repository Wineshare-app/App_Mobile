import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/repository/review_reply_repository.dart';
import 'package:wineshare_pro/util/reviews_display.dart';

final reviewReplyRepositoryProvider = Provider((_) => ReviewReplyRepository());

/// Publications lues pour l'onglet ; les avis sont celles qui portent une note.
/// 100 publications au plus, en une lecture.
const int kReviewsFetchLimit = 100;

/// Avis de la fiche du compte, les plus récents d'abord. Liste vide sans fiche.
final establishmentReviewsProvider = FutureProvider.autoDispose<List<PostModel>>((ref) async {
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) return const [];
  final posts = await ref.watch(postRepositoryProvider).fetchByEstablishment(establishment.id, limit: kReviewsFetchLimit);
  return posts.where((p) => p.reviewRating > 0).toList();
});

/// « +N ce mois-ci » : les avis (publications notées) créés depuis le 1er du mois.
final reviewsThisMonthProvider = FutureProvider.autoDispose<int>((ref) async {
  final since = startOfMonth(DateTime.now());
  final reviews = await ref.watch(establishmentReviewsProvider.future);
  return reviews.where((p) => p.createdAt != null && !p.createdAt!.isBefore(since)).length;
});

/// Réponse de l'établissement à l'avis [postId], ou null.
final reviewReplyProvider = FutureProvider.autoDispose.family<CommentModel?, String>((ref, postId) async {
  final ownerUid = (await ref.watch(myEstablishmentProvider.future))?.ownerUid;
  if (ownerUid == null) return null;
  return ref.watch(reviewReplyRepositoryProvider).replyOf(postId, ownerUid: ownerUid);
});
