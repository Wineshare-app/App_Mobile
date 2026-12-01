import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/util/reviews_display.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Feuille « Répondre à {prénom} » (spec messagerie §3.4). Une réponse par avis, sans modification.
Future<void> showReviewReplySheet(BuildContext context, PostModel post) => showWsBottomSheet<void>(
      context,
      title: 'app.reviews.reply-sheet.title'.tr(args: [post.author.firstname.isNotEmpty ? post.author.firstname : post.author.displayName]),
      child: ReviewReplyForm(post: post),
    );

class ReviewReplyForm extends ConsumerStatefulWidget {
  final PostModel post;
  const ReviewReplyForm({super.key, required this.post});

  @override
  ConsumerState<ReviewReplyForm> createState() => _ReviewReplyFormState();
}

class _ReviewReplyFormState extends ConsumerState<ReviewReplyForm> {
  final _text = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final error = validateReply(_text.text);
    setState(() => _error = error);
    final establishment = ref.read(myEstablishmentProvider).value;
    if (error != null || establishment == null || _sending) return;
    setState(() => _sending = true);
    // Capturé avant l'`await` : `ref` est inutilisable si la feuille se ferme pendant l'envoi.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(reviewReplyRepositoryProvider).reply(postId: widget.post.id, establishment: establishment, text: _text.text);
    } catch (e, st) {
      debugPrint('réponse à ${widget.post.id} impossible: $e\n$st');
      EasyLoading.showError('utils.error-default'.tr());
      if (mounted) setState(() => _sending = false);
      return;
    }
    container.invalidate(reviewReplyProvider(widget.post.id));
    EasyLoading.showToast('app.reviews.reply-sheet.sent'.tr());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          proTextField(
            controller: _text,
            hint: 'app.reviews.reply-sheet.hint'.tr(),
            minLines: 4,
            maxLines: 8,
            inputFormatters: [LengthLimitingTextInputFormatter(kReplyMaxLength)],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          if (_error != null) ProFieldError(_error!.tr()),
          sh(16),
          Button(
            themeName: UiThemeKeys.buttonPrimary,
            height: formatHeight(WsDimens.buttonHeight),
            text: 'app.reviews.reply-sheet.send'.tr(),
            isLoading: _sending,
            onTap: _send,
          ),
        ]),
      );
}
