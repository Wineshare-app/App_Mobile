import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

/// Choisit une photo (galerie / caméra), l'uploade dans Storage users/{uid}/ et met à jour userProfileImage.
Future<void> pickAndUploadAvatar(BuildContext context, UserRepository repo) async {
  final source = await pickImageSourceType(context, null);
  if (source == null) return;
  if (!context.mounted) return;
  final pick = source == ImageSource.camera ? ImageFileController.pickImageFromCamera : ImageFileController.pickImageFromGallery;
  final XFile? file = await pick(context);
  if (file == null) return;
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final ext = p.extension(file.path);
  final url = await ImageFileController.uploadFileToFirebaseStorage(file, "users/$uid/profileImage$ext");
  final bytes = await compressFile(File(file.path));
  final compressedUrl = await ImageFileController.uploadUint8ListToFirebaseStorage(bytes, "users/$uid/profileImage_compressed$ext");
  if (url != null && compressedUrl != null) {
    await repo.updateProfileImage(uid: uid, url: url, compressedUrl: compressedUrl);
  }
}
