import 'package:commun/commun.dart';

import '../model/wine_entry.dart';
import '../repository/wine_list_repository.dart';
import 'cover_upload.dart';
import 'event_submit.dart' show SubmitCancelled;
import 'wine_draft.dart';

bool _always() => true;

/// Ajout (`entry == null`) ou modification d'un vin de la carte ; rend l'id de l'entrée. Même déroulé que
/// `submitEvent` : la photo part d'abord ; si l'écran est quitté ou si l'écriture échoue ensuite, l'objet
/// Storage est supprimé et l'erreur remonte.
Future<String> submitWine({
  required WineDraft draft,
  required WineEntry? entry,
  required String establishmentId,
  required WineListRepository repo,
  required MediaStorage storage,
  bool Function() stillMounted = _always,
  void Function(double progress)? onProgress,
}) async {
  final file = draft.newImage;
  final cover = file == null ? null : await uploadCover(storage, folder: 'wines', establishmentId: establishmentId, file: file, onProgress: onProgress);
  try {
    if (!stillMounted()) throw const SubmitCancelled();
    final fields = draft.toFields(imageUrl: cover?.url);
    if (entry == null) return await repo.create(fields, establishmentId: establishmentId, wineId: draft.wineId);
    await repo.updateFields(establishmentId, entry.id, fields);
    return entry.id;
  } catch (_) {
    if (cover != null) {
      try {
        await storage.delete(cover.path);
      } catch (_) {} // le nettoyage ne doit pas masquer l'erreur d'origine
    }
    rethrow;
  }
}
