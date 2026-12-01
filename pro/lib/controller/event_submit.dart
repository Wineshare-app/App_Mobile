import 'package:commun/commun.dart';

import '../repository/event_pro_repository.dart';
import 'cover_upload.dart';
import 'event_draft.dart';

/// L'écran a été quitté entre l'envoi de l'image et l'écriture : rien n'est écrit.
class SubmitCancelled implements Exception {
  const SubmitCancelled();
}

bool _always() => true;

/// Création (`eventId == null`) ou modification d'un évènement ; rend son id (spec cycle de vie §3).
/// L'image part d'abord ; si l'écran est quitté ou si l'écriture échoue ensuite, l'objet Storage est
/// supprimé (motif du contrôleur de publication client) et l'erreur remonte.
Future<String> submitEvent({
  required EventDraft draft,
  required String? eventId,
  required EstablishmentModel establishment,
  required EventProRepository repo,
  required MediaStorage storage,
  bool Function() stillMounted = _always,
  void Function(double progress)? onProgress,
}) async {
  final file = draft.newImage;
  final cover = file == null ? null : await uploadCover(storage, folder: 'events', establishmentId: establishment.id, file: file, onProgress: onProgress);
  try {
    if (!stillMounted()) throw const SubmitCancelled();
    final fields = draft.toFields(imageUrl: cover?.url);
    if (eventId == null) return await repo.create(fields, establishment: establishment);
    await repo.updateFields(eventId, fields, establishmentId: establishment.id);
    return eventId;
  } catch (_) {
    if (cover != null) {
      try {
        await storage.delete(cover.path);
      } catch (_) {} // le nettoyage ne doit pas masquer l'erreur d'origine
    }
    rethrow;
  }
}
