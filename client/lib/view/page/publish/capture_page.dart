import 'dart:io';
import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wineshare/provider/publish_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// U5.1 (p.25). Garde le brouillon vivant (ref.watch) pendant tout le flux.
class CapturePage extends ConsumerWidget {
  const CapturePage({super.key});

  void _next(BuildContext context, WidgetRef ref, File file, PostMediaType type) {
    ref.read(publishControllerProvider.notifier).setMedia(file, type);
    context.router.push(type == PostMediaType.photo ? CropRoute(file: file) : VideoPreviewRoute(file: file));
  }

  Future<void> _gallery(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final x = await picker.pickMedia(); // photo ou vidéo, sélecteur système
    if (x == null || !context.mounted) return;
    final isVideo = x.mimeType?.startsWith('video/') ?? x.path.toLowerCase().endsWith('.mp4');
    _next(context, ref, File(x.path), isVideo ? PostMediaType.video : PostMediaType.photo);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(publishControllerProvider);
    return WsCameraView(
      labels: WsCameraLabels(
        photo: 'app.publish.capture.photo'.tr(), video: 'app.publish.capture.video'.tr(), hint: 'app.publish.capture.hint'.tr(),
        unavailableTitle: 'app.publish.capture.unavailable-title'.tr(), unavailableMessage: 'app.publish.capture.unavailable-message'.tr(), settings: 'app.publish.capture.settings'.tr(),
      ),
      onCaptured: (file, type) => _next(context, ref, file, type),
      onGallery: () => _gallery(context, ref),
      onClose: () => context.router.pop(),
      onOpenSettings: openAppSettings,
      onError: () => EasyLoading.showError('app.publish.error.camera'.tr()),
    );
  }
}
