import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../models/comment_model.dart';
import '../../models/post_model.dart';
import '../../utils/relative_time.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import 'ws_action_sheet.dart';
import 'ws_avatar.dart';
import 'ws_confirm_dialog.dart';
import 'ws_empty_state.dart';
import 'ws_star_rating.dart';

class WsCommentsLabels {
  final String title, hint, emptyTitle, emptyMessage;
  /// Actions sur ses propres commentaires : feuille d'actions, puce du mode édition, confirmation de suppression.
  final String actionsTitle, edit, delete, editing, deleteTitle, deleteMessage, deleteConfirm, cancel;
  const WsCommentsLabels({
    required this.title, required this.hint, required this.emptyTitle, required this.emptyMessage,
    required this.actionsTitle, required this.edit, required this.delete, required this.editing,
    required this.deleteTitle, required this.deleteMessage, required this.deleteConfirm, required this.cancel,
  });
}

enum _OwnAction { edit, delete }

/// Feuille « Commentaires » (Figma 477:5129 / 477:5283, p.15) : liste chronologique, notes, réponses `@Nom`, saisie avec étoiles.
///
/// Sur SES commentaires (`sender.id == currentUserId`, avec [onEdit] et [onDelete] fournis), « ⋯ » ouvre « Modifier » /
/// « Supprimer » au lieu de [onMore] : « Modifier » passe le champ de saisie en mode édition (texte et étoiles préremplis,
/// la puce l'annule), « Supprimer » demande confirmation puis appelle [onDelete]. Ces deux callbacks gèrent leurs erreurs.
Future<void> showWsCommentsSheet(
  BuildContext context, {
  required Stream<List<CommentModel>> comments,
  required WsCommentsLabels labels,
  Set<String> blockedIds = const {},
  /// Quand fourni, prend le pas sur [blockedIds] et permet à la feuille de se refiltrer en direct
  /// (ex. blocage d'un auteur pendant que la feuille est ouverte).
  ValueListenable<Set<String>>? blockedIdsListenable,
  required bool canInteract,
  /// Doit gérer et afficher ses propres erreurs : la feuille ne les intercepte pas (commun n'a pas de toast).
  required Future<void> Function(String text, double? note, CommentReplyTo? replyTo) onSend,
  required void Function(CommentModel comment) onMore,
  VoidCallback? onRequireLogin,
  void Function(PostAuthor sender)? onSenderTap,
  String? currentUserId,
  Future<void> Function(CommentModel comment, String text, double? note)? onEdit,
  Future<void> Function(CommentModel comment)? onDelete,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WsColor.feedBackground,
      barrierColor: WsColor.overlay,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.radiusSheet)))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .9,
        minChildSize: .5,
        maxChildSize: .95,
        builder: (ctx, scroll) => _CommentsBody(
          comments: comments, labels: labels, blockedIds: blockedIds, blockedIdsListenable: blockedIdsListenable, canInteract: canInteract,
          onSend: onSend, onMore: onMore, onRequireLogin: onRequireLogin, onSenderTap: onSenderTap, scroll: scroll,
          currentUserId: currentUserId, onEdit: onEdit, onDelete: onDelete,
        ),
      ),
    );

class _CommentsBody extends StatefulWidget {
  final Stream<List<CommentModel>> comments;
  final WsCommentsLabels labels;
  final Set<String> blockedIds;
  final ValueListenable<Set<String>>? blockedIdsListenable;
  final bool canInteract;
  final Future<void> Function(String, double?, CommentReplyTo?) onSend;
  final void Function(CommentModel) onMore;
  final VoidCallback? onRequireLogin;
  final void Function(PostAuthor sender)? onSenderTap;
  final ScrollController scroll;
  final String? currentUserId;
  final Future<void> Function(CommentModel comment, String text, double? note)? onEdit;
  final Future<void> Function(CommentModel comment)? onDelete;
  const _CommentsBody({required this.comments, required this.labels, required this.blockedIds, required this.blockedIdsListenable, required this.canInteract, required this.onSend, required this.onMore, required this.onRequireLogin, required this.onSenderTap, required this.scroll, required this.currentUserId, required this.onEdit, required this.onDelete});

  @override
  State<_CommentsBody> createState() => _CommentsBodyState();
}

class _CommentsBodyState extends State<_CommentsBody> {
  final _text = TextEditingController();
  double _note = 0;
  CommentReplyTo? _replyTo;
  CommentModel? _editing;
  bool _sending = false;
  bool _alreadyRated = false; // dernier état du flux : l'envoi suit la même règle que l'affichage des étoiles
  late Set<String> _blockedIds = widget.blockedIdsListenable?.value ?? widget.blockedIds;

  @override
  void initState() {
    super.initState();
    widget.blockedIdsListenable?.addListener(_onBlockedIdsChanged);
  }

  void _onBlockedIdsChanged() => setState(() => _blockedIds = widget.blockedIdsListenable!.value);

  @override
  void dispose() {
    widget.blockedIdsListenable?.removeListener(_onBlockedIdsChanged);
    _text.dispose();
    super.dispose();
  }

  bool _isMine(CommentModel c) => widget.currentUserId != null && widget.onEdit != null && widget.onDelete != null && c.sender.id == widget.currentUserId;

  void _reset() => setState(() {
        _text.clear();
        _note = 0;
        _replyTo = null;
        _editing = null;
      });

  void _startEdit(CommentModel c) => setState(() {
        _editing = c;
        _replyTo = null;
        _text.text = c.commentary;
        _note = c.note ?? 0;
      });

  void _startReply(CommentModel c) {
    if (_editing != null) _reset(); // le texte de l'édition n'est pas celui d'une réponse
    setState(() => _replyTo = CommentReplyTo(commentId: c.id, name: c.sender.displayName));
  }

  Future<void> _more(CommentModel c) async {
    if (!_isMine(c)) return widget.onMore(c);
    final action = await showWsActionSheet<_OwnAction>(context, title: widget.labels.actionsTitle, actions: [
      WsSheetAction(label: widget.labels.edit, value: _OwnAction.edit),
      WsSheetAction(label: widget.labels.delete, value: _OwnAction.delete, destructive: true),
    ]);
    if (action == null || !mounted) return;
    switch (action) {
      case _OwnAction.edit:
        _startEdit(c);
      case _OwnAction.delete:
        final ok = await showWsConfirmDialog(
          context,
          icon: WsGlyphs.trash,
          title: widget.labels.deleteTitle,
          message: widget.labels.deleteMessage,
          confirmLabel: widget.labels.deleteConfirm,
          cancelLabel: widget.labels.cancel,
          destructive: true,
        );
        if (!ok || !mounted) return;
        await widget.onDelete!(c);
        if (mounted && _editing?.id == c.id) _reset(); // ne pas enregistrer sur un commentaire disparu
    }
  }

  Future<void> _send() async {
    if (!widget.canInteract) {
      widget.onRequireLogin?.call();
      return;
    }
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final editing = _editing;
      if (editing != null) {
        await widget.onEdit!(editing, text, editing.isReply || _note == 0 || (_alreadyRated && (editing.note ?? 0) == 0) ? null : _note);
      } else {
        await widget.onSend(text, _replyTo == null && _note > 0 && !_alreadyRated ? _note : null, _replyTo);
      }
      if (mounted) _reset();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<CommentModel>>(
        stream: widget.comments,
        builder: (context, snap) {
          final items = (snap.data ?? const <CommentModel>[]).where((c) => !_blockedIds.contains(c.sender.id)).toList();
          // Une seule note par personne et par post : les étoiles disparaissent dès que l'auteur a un commentaire racine noté.
          final alreadyRated = _alreadyRated = widget.currentUserId != null && items.any((c) => c.sender.id == widget.currentUserId && !c.isReply && (c.note ?? 0) > 0);
          final editing = _editing;
          final showNote = editing != null ? !editing.isReply && ((editing.note ?? 0) > 0 || !alreadyRated) : _replyTo == null && !alreadyRated;
          return Column(children: [
            sh(8),
            Center(child: Container(width: formatWidth(80), height: 4, decoration: BoxDecoration(color: WsColor.border, borderRadius: BorderRadius.circular(2)))),
            Padding(
              padding: EdgeInsets.fromLTRB(formatWidth(28), formatHeight(24), formatWidth(28), formatHeight(8)),
              child: Align(alignment: Alignment.centerLeft, child: Text(widget.labels.title, style: WsText.sheetTitle)),
            ),
            Expanded(
              child: snap.connectionState == ConnectionState.waiting
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? WsEmptyState(icon: WsGlyphs.message, title: widget.labels.emptyTitle, message: widget.labels.emptyMessage)
                      : ListView.separated(
                          controller: widget.scroll,
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, thickness: .5, color: WsColor.border),
                          itemBuilder: (_, i) => _CommentTile(
                            comment: items[i],
                            onReply: () => _startReply(items[i]),
                            onMore: () => _more(items[i]),
                            onSenderTap: widget.onSenderTap,
                          ),
                        ),
            ),
            _InputBar(
              controller: _text, hint: widget.labels.hint, note: _note, sending: _sending, canInteract: widget.canInteract,
              chip: editing != null ? widget.labels.editing : (_replyTo == null ? null : '@${_replyTo!.name}'),
              showNote: showNote,
              // En édition, `note` absente = inchangée côté dépôt : on ne laisse pas « vider » les étoiles (ce ne serait pas enregistré).
              onNote: (v) => setState(() => _note = v == _note && _editing == null ? 0 : v),
              onCancelChip: _reset,
              onSend: _send,
            ),
          ]);
        },
      );
}

class _CommentTile extends StatelessWidget {
  final CommentModel comment;
  final VoidCallback onReply, onMore;
  final void Function(PostAuthor sender)? onSenderTap;
  const _CommentTile({required this.comment, required this.onReply, required this.onMore, required this.onSenderTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(formatWidth(27), formatHeight(10), formatWidth(27), formatHeight(4)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            onTap: onSenderTap == null ? null : () => onSenderTap!(comment.sender),
            child: Padding(padding: EdgeInsets.only(top: formatHeight(6)), child: WsAvatar(url: comment.sender.avatarUrl, size: WsDimens.commentAvatar)),
          ),
          sw(16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onSenderTap == null ? null : () => onSenderTap!(comment.sender),
                    child: Text(comment.sender.displayName, style: WsText.commentName, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                if (comment.note != null) WsStarRating(value: comment.note!),
              ]),
              if (comment.sendAt != null) Text(relativeTimeFr(comment.sendAt!), style: WsText.commentTime),
              sh(6),
              Text.rich(TextSpan(children: [
                if (comment.replyTo != null) TextSpan(text: '@${comment.replyTo!.name} ', style: WsText.mention),
                TextSpan(text: comment.commentary),
              ]), style: WsText.commentBody),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: const Icon(WsGlyphs.undoArrow, color: WsColor.navy), onPressed: onReply),
                sw(12),
                IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 40, minHeight: 40), icon: const Icon(WsGlyphs.more, color: WsColor.navy), onPressed: onMore),
              ]),
            ]),
          ),
        ]),
      );
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final double note;
  /// Puce au-dessus du champ : « @Nom » (réponse) ou libellé du mode édition ; la croix l'annule.
  final String? chip;
  final bool showNote, sending, canInteract;
  final ValueChanged<double> onNote;
  final VoidCallback onCancelChip, onSend;
  const _InputBar({required this.controller, required this.hint, required this.note, required this.chip, required this.showNote, required this.sending, required this.canInteract, required this.onNote, required this.onCancelChip, required this.onSend});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(formatWidth(9), formatHeight(7), formatWidth(9), MediaQuery.of(context).viewInsets.bottom + formatHeight(12)),
        decoration: BoxDecoration(
          color: WsColor.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.sheetTopRadius))),
          border: Border.all(color: WsColor.inputBorder, width: .4),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (chip != null)
            Padding(
              padding: EdgeInsets.only(left: formatWidth(8), bottom: formatHeight(6)),
              child: InputChip(label: Text(chip!, style: WsText.mention), onDeleted: onCancelChip, deleteIconColor: WsColor.linkBlue, backgroundColor: WsColor.postSurface, side: BorderSide.none),
            ),
          if (showNote)
            Padding(padding: EdgeInsets.only(left: formatWidth(12), bottom: formatHeight(6)), child: WsStarRating(key: const Key('comment-note'), value: note, onChanged: onNote)),
          Row(children: [
            Expanded(
              child: Container(
                height: formatHeight(WsDimens.inputHeight),
                decoration: BoxDecoration(color: WsColor.postSurface, borderRadius: BorderRadius.circular(r(WsDimens.inputRadius)), border: Border.all(color: WsColor.inputBorder, width: .4)),
                child: Row(children: [
                  sw(9),
                  const _EmojiGlyph(),
                  sw(7),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      textCapitalization: TextCapitalization.sentences,
                      style: WsText.commentInput,
                      minLines: 1, maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(hintText: hint, hintStyle: WsText.commentInput.copyWith(color: WsColor.navy50), border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                    ),
                  ),
                ]),
              ),
            ),
            sw(8),
            // Champ vide : avion désactivé pour un connecté ; l'invité garde le sien actif pour voir le mur de connexion.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (_, value, _) => IconButton(
                padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                icon: sending ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(WsGlyphs.send, color: WsColor.primaryFeed, size: 24),
                onPressed: sending || (canInteract && value.text.trim().isEmpty) ? null : onSend,
              ),
            ),
          ]),
        ]),
      );
}

/// Pictogramme décoratif du champ (p-015) : export Figma « emoji_commentaire.svg », visage plein #7D8591 au sourire évidé.
class _EmojiGlyph extends StatelessWidget {
  const _EmojiGlyph();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 24, height: 24, child: CustomPaint(painter: _EmojiPainter()));
}

class _EmojiPainter extends CustomPainter {
  const _EmojiPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final disc = Path()..addOval(Rect.fromCircle(center: const Offset(11.97, 12), radius: 10));
    final smile = Path()
      ..moveTo(17.4, 16.43)
      ..cubicTo(16.17, 18.2, 14.15, 19.25, 12, 19.25)
      ..cubicTo(9.85, 19.25, 7.83, 18.2, 6.6, 16.43)
      ..cubicTo(6.36, 16.09, 6.45, 15.62, 6.79, 15.39)
      ..cubicTo(7.13, 15.15, 7.6, 15.24, 7.83, 15.58)
      ..cubicTo(8.78, 16.94, 10.34, 17.76, 12, 17.76)
      ..cubicTo(13.66, 17.76, 15.22, 16.95, 16.17, 15.58)
      ..cubicTo(16.41, 15.24, 16.87, 15.16, 17.21, 15.39)
      ..cubicTo(17.56, 15.62, 17.64, 16.09, 17.4, 16.43)
      ..close();
    final face = Path.combine(PathOperation.difference, disc, smile).transform((Matrix4.diagonal3Values(size.width / 24, size.width / 24, 1)).storage);
    canvas.drawPath(face, Paint()..color = const Color(0xFF7D8591));
  }

  @override
  bool shouldRepaint(_EmojiPainter old) => false;
}
