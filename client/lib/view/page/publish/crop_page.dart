import 'dart:io';
import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare/provider/publish_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';

class CropPage extends ConsumerWidget {
  final File file;
  const CropPage({super.key, required this.file});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WsImageCropper(
        source: file,
        aspectRatio: WsDimens.feedMediaAspect(MediaQuery.sizeOf(context).width),
        title: 'app.publish.crop.title'.tr(), cropLabel: 'app.publish.crop.crop'.tr(), rotateLabel: 'app.publish.crop.rotate'.tr(),
        onClose: () => context.router.pop(),
        onDone: (cropped) {
          ref.read(publishControllerProvider.notifier).setMedia(cropped, PostMediaType.photo);
          context.router.push(PublishFormRoute(file: cropped, type: PostMediaType.photo));
        },
      );
}
