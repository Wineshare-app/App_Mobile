import 'package:commun/commun.dart';

import '../repository/promotion_pro_repository.dart';
import 'cover_upload.dart';
import 'event_submit.dart' show SubmitCancelled;
import 'promo_draft.dart';

bool _always() => true;

/// Création (`promotionId == null`) ou modification d'une promotion ; rend son id. Même déroulé que
/// `submitEvent` : l'image part d'abord ; si l'écran est quitté ou si l'écriture échoue ensuite, l'objet
/// Storage est supprimé et l'erreur remonte.
Future<String> submitPromotion({
  required PromoDraft draft,
  required String? promotionId,
  required EstablishmentModel establishment,
  required PromotionProRepository repo,
  required MediaStorage storage,
  bool Function() stillMounted = _always,
  void Function(double progress)? onProgress,
}) async {
  final file = draft.newImage;
  final cover = file == null ? null : await uploadCover(storage, folder: 'promotions', establishmentId: establishment.id, file: file, onProgress: onProgress);
  try {
    if (!stillMounted()) throw const SubmitCancelled();
    final fields = draft.toPromotion(imageUrl: cover?.url).toFields();
    if (promotionId == null) return await repo.create(fields, establishmentId: establishment.id);
    await repo.updateFields(promotionId, fields, establishmentId: establishment.id);
    return promotionId;
  } catch (_) {
    if (cover != null) {
      try {
        await storage.delete(cover.path);
      } catch (_) {} // le nettoyage ne doit pas masquer l'erreur d'origine
    }
    rethrow;
  }
}
