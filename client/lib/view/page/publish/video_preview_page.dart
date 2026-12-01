import 'dart:io';
import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/routes/app_router.gr.dart';

class VideoPreviewPage extends StatelessWidget {
  final File file;
  const VideoPreviewPage({super.key, required this.file});

  @override
  Widget build(BuildContext context) => WsVideoPreview(
        file: file,
        tooLongLabel: 'app.publish.capture.too-long'.tr(),
        onClose: () => context.router.pop(),
        onDone: () => context.router.push(PublishFormRoute(file: file, type: PostMediaType.video)),
      );
}
