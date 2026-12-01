import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/feed_provider.dart';

/// Modifier sa publication : description et note seulement (établissement, vin et médias restent figés).
/// Ne touche jamais à la note d'expérience (`posts.establishmentRating`, posée sur l'écran de succès) : seule `rating` change.
Future<void> showEditPostSheet(BuildContext context, WidgetRef ref, PostModel post) {
  final posts = ref.read(postRepositoryProvider);
  return showWsBottomSheet<void>(
    context,
    title: 'app.feed.comments.edit'.tr(),
    child: _EditPostForm(
      post: post,
      onSave: (description, rating) async {
        try {
          await posts.updateContent(postId: post.id, description: description, rating: rating);
          return true;
        } catch (_) {
          EasyLoading.showError('app.feed.action-failed'.tr());
          return false;
        }
      },
    ),
  );
}

class _EditPostForm extends StatefulWidget {
  final PostModel post;
  final Future<bool> Function(String description, double rating) onSave;
  const _EditPostForm({required this.post, required this.onSave});

  @override
  State<_EditPostForm> createState() => _EditPostFormState();
}

class _EditPostFormState extends State<_EditPostForm> {
  late final TextEditingController _text = TextEditingController(text: widget.post.description);
  late double _rating = widget.post.rating;
  bool _saving = false;

  bool get _canSave => !_saving && _rating > 0 && _text.text.trim().isNotEmpty;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await widget.onSave(_text.text.trim(), _rating);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        WsRatingRow(value: _rating, onChanged: (v) => setState(() => _rating = v)),
        sh(16),
        Container(
          decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
          padding: EdgeInsets.symmetric(horizontal: formatWidth(16), vertical: formatHeight(14)),
          child: TextField(
            controller: _text, minLines: 4, maxLines: 8, style: WsText.formValue, textCapitalization: TextCapitalization.sentences, inputFormatters: [LengthLimitingTextInputFormatter(2000)],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: 'app.publish.form.comment-hint'.tr(), hintStyle: WsText.formHint, border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
          ),
        ),
        sh(16),
        Button(
          text: 'app.feed.actions.save'.tr(),
          themeName: UiThemeKeys.buttonPrimary, enabled: _canSave, isLoading: _saving, showLoader: false,
          onTap: _save, height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
          decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        ),
      ]);
}
