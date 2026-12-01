import 'dart:io';
import 'dart:typed_data';
import 'package:core_kosmos/core_kosmos.dart' show compressFile;
import 'package:firebase_storage/firebase_storage.dart';

/// Côté court visé pour une photo envoyée (px) et qualité JPEG. Une photo plus petite n'est jamais agrandie.
/// Un seul réglage pour les deux apps : 1080 px couvre un écran de téléphone en pleine largeur.
const int kPhotoShortSide = 1080;
const int kPhotoQuality = 80;

/// Seules les photos JPEG sont réduites avant l'envoi : une vidéo, un PDF ou un PNG (transparence) partent tels quels.
bool isShrinkablePhoto(String? contentType) => contentType == 'image/jpeg';

/// Réduit une photo avant l'envoi : orientation EXIF appliquée, métadonnées (dont la position GPS) retirées. Sur une
/// erreur, ou sans gain de poids, `compressFile` rend l'original, métadonnées comprises : une photo déjà petite part donc
/// telle quelle (vu sur iPhone : photo de la caméra de l'app, 683 px après recadrage, marque et modèle conservés).
Future<Uint8List> shrinkPhoto(File file) => compressFile(file, minWidth: kPhotoShortSide, minHeight: kPhotoShortSide, quality: kPhotoQuality);

/// Upload vers Firebase Storage avec progression (spec §3). Non testé unitairement (SDK natif) — vérifié sur device.
/// L'instance est résolue paresseusement pour que les sous-classes de test n'aient pas besoin de Firebase.
class MediaStorage {
  final FirebaseStorage? _storage;
  MediaStorage([this._storage]);

  /// Les photos JPEG sont réduites ([shrinkPhoto]) ; le reste est envoyé tel quel.
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    final ref = (_storage ?? FirebaseStorage.instance).ref(path);
    final metadata = contentType == null ? null : SettableMetadata(contentType: contentType);
    final task = isShrinkablePhoto(contentType) ? ref.putData(await shrinkPhoto(file), metadata) : ref.putFile(file, metadata);
    if (onProgress != null) {
      task.snapshotEvents.listen((s) => onProgress(s.totalBytes == 0 ? 0 : s.bytesTransferred / s.totalBytes), onError: (_) {});
    }
    final snap = await task;
    return snap.ref.getDownloadURL();
  }

  /// Envoi SANS URL de téléchargement : pour un fichier que l'expéditeur n'a pas le droit de relire (pièces KYB du pro,
  /// lisibles par un administrateur seul), où `getDownloadURL` serait refusé. Seul le chemin est conservé en base.
  Future<void> put({required String path, required File file, required String contentType}) async {
    await (_storage ?? FirebaseStorage.instance).ref(path).putFile(file, SettableMetadata(contentType: contentType));
  }

  /// Suppression best-effort (ex. nettoyage après un envoi abandonné) : les erreurs sont avalées.
  Future<void> delete(String path) async {
    try {
      await (_storage ?? FirebaseStorage.instance).ref(path).delete();
    } catch (_) {}
  }
}
