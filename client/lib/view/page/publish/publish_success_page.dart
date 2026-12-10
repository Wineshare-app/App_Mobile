import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare/config/skeleton_config.dart';
import 'package:wineshare/provider/feed_provider.dart';

/// U5.5 (p.28). La note d'expérience est rattachée à la publication (`posts.establishmentRating`) ; « Plus tard » n'écrit rien.
class PublishSuccessPage extends HookConsumerWidget {
  final PostModel post;
  const PublishSuccessPage({super.key, required this.post});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rating = useState(0.0);
    final submitting = useState(false);
    Future<void> submit() async {
      if (rating.value == 0) return;
      submitting.value = true;
      try {
        await ref.read(postRepositoryProvider).rateExperience(postId: post.id, note: rating.value.round());
        EasyLoading.showToast('app.publish.success.rated'.tr());
        if (context.mounted) backToShell(context);
      } catch (_) {
        submitting.value = false;
        EasyLoading.showError('app.publish.error.rate'.tr());
      }
    }

    // Texte selon le lieu : référencé, sans lieu, à la maison (avec ou sans caviste). Rien à noter hors d'un établissement.
    final placeName = post.establishment.name;
    final bought = post.boughtAt?.name ?? '';
    final message = post.isAtHome
        ? (bought.isEmpty ? 'app.publish.success.message-home'.tr() : 'app.publish.success.message-home-bought'.tr(namedArgs: {'place': bought}))
        : post.salonId != null || post.establishmentId.isEmpty
            ? (post.salonId != null ? 'app.publish.success.message-place'.tr(namedArgs: {'place': placeName}) : 'app.publish.success.message-no-place'.tr())
            : 'app.publish.success.message-place'.tr(namedArgs: {'place': placeName});
    if (post.salonId != null || post.establishmentId.isEmpty) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) backToShell(context);
        },
        child: Scaffold(
          backgroundColor: WsColor.feedBackground,
          body: SafeArea(
            child: WsEmptyState(
              icon: WsGlyphs.calendar,
              title: 'app.publish.success.title-online'.tr(),
              message: message,
              actionLabel: 'app.publish.success.later'.tr(),
              onAction: () => backToShell(context),
            ),
          ),
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) backToShell(context);
      },
      child: Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: WsPublishSuccess(
            title: 'app.publish.success.title-online'.tr(), message: message,
            ratePrefix: 'app.publish.success.rate-prefix'.tr(), placeName: post.establishment.name,
            rating: rating.value, onRating: (v) => rating.value = v,
            submitLabel: 'app.publish.success.rate-submit'.tr(), laterLabel: 'app.publish.success.later'.tr(),
            onSubmit: submit, onLater: () => backToShell(context), submitting: submitting.value,
          ),
        ),
      ),
    );
  }
}
