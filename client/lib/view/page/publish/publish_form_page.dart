import 'dart:async';
import 'dart:io';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:wineshare/controller/publish_controller.dart';
import 'package:wineshare/provider/publish_provider.dart';
import 'package:wineshare/util/meta_events.dart';
import 'package:wineshare/view/page/publish/publish_place_page.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// U5.3 (p.26/p.27).
class PublishFormPage extends HookConsumerWidget {
  final File file;
  final PostMediaType type;
  const PublishFormPage({super.key, required this.file, required this.type});

  Future<File?> _thumbnail(File video) async {
    final dir = await getTemporaryDirectory();
    final path = await VideoThumbnail.thumbnailFile(video: video.path, thumbnailPath: dir.path, imageFormat: ImageFormat.JPEG, maxWidth: 750, quality: 80);
    return path == null ? null : File(path);
  }

  Future<bool> _confirmLeave(BuildContext context, PublishState s) async => !s.isDirty ||
      await showWsConfirmDialog(context, icon: WsGlyphs.logout, title: 'app.publish.form.leave-title'.tr(), message: 'app.publish.form.leave-message'.tr(), confirmLabel: 'app.publish.form.leave-confirm'.tr(), cancelLabel: 'utils.cancel'.tr(), destructive: true);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishControllerProvider);
    final controller = ref.read(publishControllerProvider.notifier);
    final wine = useTextEditingController(text: state.wineName);
    final description = useTextEditingController(text: state.description);
    useEffect(() {
      Future.microtask(() async {
        await controller.load();
        await controller.detect();
      });
      return null;
    }, const []);

    Future<void> submit() async {
      final user = ref.read(userProvider).user;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (user == null || uid == null) return;
      final firstPost = await MetaEvents.isFirstPost(uid);
      final post = await controller.publish(
        uid: uid,
        author: PostAuthor(id: uid, firstname: user.firstname ?? '', lastname: user.lastname ?? '', pseudo: user.pseudo ?? '', userProfileImage: user.userProfileImage),
        thumbnail: _thumbnail,
      );
      if (post != null && firstPost) unawaited(MetaEvents.firstPost());
      if (!context.mounted) return;
      if (post == null) {
        EasyLoading.showError('app.publish.error.upload'.tr());
        return;
      }
      context.router.replace(PublishSuccessRoute(post: post));
    }

    // Le lieu vient APRÈS le vin, la note et les impressions : « Continuer » ouvre l'écran du lieu, puis (sans lieu) le rappel des avantages
    // avant l'envoi. Jamais de blocage : « Publier sans lieu » envoie.
    Future<void> next() async {
      FocusManager.instance.primaryFocus?.unfocus();
      while (true) {
        final chosen = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const PublishPlacePage()));
        if (chosen != true || !context.mounted) return;
        final s = ref.read(publishControllerProvider);
        if (!s.noPlace || s.atHome) break;
        final addPlace = await _showPlaceReminder(context);
        if (!context.mounted || addPlace == null) return;
        if (!addPlace) break;
        controller.clearPlace();
      }
      await submit();
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave(context, state) && context.mounted) context.router.popUntilRoot();
      },
      child: Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(
              title: 'app.publish.form.title'.tr(), titleStyle: WsText.feedTitle,
              onBack: () async {
                if (await _confirmLeave(context, state) && context.mounted) context.router.popUntilRoot();
              },
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(24)),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
                    // Même ratio que dans le fil (portrait 9:16) : l'aperçu montre le cadrage réel.
                    child: AspectRatio(
                      aspectRatio: WsDimens.postMediaAspect,
                      child: type == PostMediaType.photo
                          ? Image.file(file, fit: BoxFit.cover)
                          : _VideoBlock(file: file),
                    ),
                  ),
                  sh(16),
                  Text.rich(TextSpan(text: 'app.publish.form.wine'.tr(), style: WsText.formLabel, children: [TextSpan(text: 'app.publish.form.wine-optional'.tr(), style: WsText.formLabelHint)])),
                  sh(8),
                  WsWineField(
                    controller: wine, hint: 'app.publish.form.wine-hint'.tr(),
                    suggestionsOf: (p) {
                      controller.setWine(p);
                      return controller.suggestWines(p);
                    },
                    onPicked: (w) => controller.setWine(w.name, id: w.id),
                  ),
                  sh(16),
                  Text.rich(TextSpan(text: 'app.publish.form.rating'.tr(), style: WsText.formLabel, children: [TextSpan(text: '*', style: WsText.formLabel.copyWith(color: WsColor.danger))])),
                  sh(8),
                  WsRatingRow(value: state.rating, onChanged: controller.setRating),
                  sh(16),
                  Text.rich(TextSpan(text: 'app.publish.form.comment'.tr(), style: WsText.formLabel, children: [TextSpan(text: '*', style: WsText.formLabel.copyWith(color: WsColor.danger))])),
                  sh(8),
                  Container(
                    decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
                    padding: EdgeInsets.symmetric(horizontal: formatWidth(16), vertical: formatHeight(14)),
                    child: TextField(
                      controller: description, minLines: 4, maxLines: 8, style: WsText.formValue, textCapitalization: TextCapitalization.sentences, inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                      onChanged: controller.setDescription,
                      decoration: InputDecoration(hintText: 'app.publish.form.comment-hint'.tr(), hintStyle: WsText.formHint, border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(14), formatWidth(WsDimens.hPadding), formatHeight(22)),
              decoration: const BoxDecoration(color: WsColor.white, boxShadow: [BoxShadow(color: WsColor.bottomBarShadow, offset: Offset(0, -4), blurRadius: 12)]),
              child: Button(
                text: state.uploading ? 'app.publish.form.uploading'.tr(namedArgs: {'percent': (state.progress * 100).round().toString()}) : 'app.publish.form.continue'.tr(),
                themeName: UiThemeKeys.buttonPrimary, enabled: controller.canContinue, isLoading: false, showLoader: false,
                onTap: next, height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
                decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
                buttonTextStyle: WsText.publishButton,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Aperçu de la vidéo dans le formulaire : première image, toucher = lecture / pause.
class _VideoBlock extends StatefulWidget {
  final File file;
  const _VideoBlock({required this.file});

  @override
  State<_VideoBlock> createState() => _VideoBlockState();
}

class _VideoBlockState extends State<_VideoBlock> {
  late final VideoPlayerController _video = VideoPlayerController.file(widget.file);

  @override
  void initState() {
    super.initState();
    _video.setLooping(true);
    _video.initialize().catchError((_) {}); // échec : le fond noir et l'icône restent
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: _video,
        builder: (_, v, _) => GestureDetector(
          onTap: v.isInitialized ? () => v.isPlaying ? _video.pause() : _video.play() : null,
          child: ColoredBox(
            color: WsColor.black,
            child: Stack(fit: StackFit.expand, children: [
              if (v.isInitialized) FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: v.size.width, height: v.size.height, child: VideoPlayer(_video))),
              if (!v.isPlaying) const Center(child: Icon(Iconsax.play5, color: WsColor.white, size: 40)),
            ]),
          ),
        ),
      );
}

/// Écran 5 : rappel des avantages quand aucun lieu n'est indiqué. `true` = ajouter le lieu, `false` = publier sans lieu, null = fermé.
Future<bool?> _showPlaceReminder(BuildContext context) => showWsBottomSheet<bool>(
      context,
      title: 'app.publish.reminder.title'.tr(),
      child: Builder(
        builder: (sheet) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final k in ['discover', 'page', 'badge'])
            Padding(padding: EdgeInsets.only(bottom: formatHeight(8)), child: Text('app.publish.reminder.$k'.tr(), style: WsText.bodySecondary)),
          sh(12),
          Button(
            text: 'app.publish.reminder.add'.tr(), themeName: UiThemeKeys.buttonPrimary, isLoading: false, showLoader: false, onTap: () => Navigator.of(sheet).pop(true),
            height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            buttonTextStyle: WsText.publishButton,
          ),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(sheet).pop(false),
              child: Padding(padding: EdgeInsets.all(formatWidth(12)), child: Text('app.publish.reminder.skip'.tr(), style: WsText.bodySecondary)),
            ),
          ),
        ]),
      ),
    );
