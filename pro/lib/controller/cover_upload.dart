import 'dart:io';

import 'package:commun/commun.dart';

typedef CoverUpload = ({String path, String url});

/// Envoie une couverture sous `{folder}/{establishmentId}/{millis}.jpg` et rend le chemin (utile pour
/// supprimer l'objet si l'écriture Firestore qui suit échoue) et l'URL de téléchargement, seule valeur
/// écrite en base. [onProgress] rend l'avancement de l'envoi (0 à 1).
Future<CoverUpload> uploadCover(MediaStorage storage, {required String folder, required String establishmentId, required File file, void Function(double progress)? onProgress}) async {
  final path = '$folder/$establishmentId/${DateTime.now().millisecondsSinceEpoch}.jpg';
  final url = await storage.upload(path: path, file: file, contentType: 'image/jpeg', onProgress: onProgress);
  return (path: path, url: url);
}
