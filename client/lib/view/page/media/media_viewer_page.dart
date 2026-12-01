import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/util/require_login.dart';

class MediaViewerPage extends ConsumerWidget {
  final PostModel post;
  final int initialIndex;
  const MediaViewerPage({super.key, required this.post, this.initialIndex = 0});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WsMediaViewer(
        media: post.media,
        initialIndex: initialIndex,
        onClose: () => context.router.pop(),
        onShare: () async {
          if (await requireLogin(context)) await PostActions.share(ref, post);
        },
      );
}
