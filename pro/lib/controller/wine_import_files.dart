import 'dart:io';
import 'dart:ui' show Rect;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:share_plus/share_plus.dart';
import 'package:wineshare_pro/util/wine_csv.dart';

/// Choisit un CSV. `null` = sélection annulée ; `bytes` `null` = fichier de plus de [kWineCsvMaxBytes], non lu.
Future<({String name, List<int>? bytes})?> pickWineCsv() async {
  final result = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['csv']);
  final picked = result?.files.firstOrNull;
  if (picked == null) return null;
  // Application mobile : le sélecteur donne toujours un chemin (copie en cache).
  final file = File(picked.path!);
  // La taille d'abord : on ne charge pas en mémoire un fichier qu'on va refuser.
  if (await file.length() > kWineCsvMaxBytes) return (name: picked.name, bytes: null);
  return (name: picked.name, bytes: await file.readAsBytes());
}

/// Ouvre la feuille de partage native avec le fichier modèle de l'application.
Future<void> shareWineTemplate(Rect? origin) async {
  const name = 'modele-carte-des-vins.csv';
  final data = await rootBundle.load('assets/templates/$name');
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(bytes, name: name, mimeType: 'text/csv')],
    fileNameOverrides: [name],
    sharePositionOrigin: origin,
  ));
}
