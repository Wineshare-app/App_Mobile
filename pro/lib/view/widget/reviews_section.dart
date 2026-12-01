import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/util/reviews_display.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/pro_review_card.dart';
import 'package:wineshare_pro/view/widget/review_reply_sheet.dart';

/// Sous-onglet « Avis clients » de la messagerie (spec messagerie §3.4) : synthèse, puis les
/// publications notées faites sur place, avec « Répondre » et « Signaler ». [query] filtre par
/// auteur ou texte, sans accents ni casse.
class ReviewsSection extends ConsumerWidget {
  final String query;
  const ReviewsSection({super.key, this.query = ''});

  EdgeInsets get _hPad => EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final establishment = ref.watch(myEstablishmentProvider).value;
    return ref.watch(establishmentReviewsProvider).when(
          loading: () => const Center(child: CircularProgressIndicator(color: WsColor.primary)),
          error: (_, _) => WsEmptyState(
            icon: Iconsax.warning_2,
            title: 'app.reviews.error.title'.tr(),
            message: 'app.reviews.error.message'.tr(),
            actionLabel: 'app.reviews.error.retry'.tr(),
            onAction: () => ref.invalidate(establishmentReviewsProvider),
          ),
          data: (reviews) {
            final summary = establishment == null ? null : _SummaryCard(establishment: establishment);
            if (reviews.isEmpty) {
              return Column(children: [
                if (summary != null) Padding(padding: _hPad.copyWith(top: formatHeight(WsDimens.eventCardGap)), child: summary),
                Expanded(child: WsEmptyState(icon: WsGlyphs.star, title: 'app.reviews.empty.title'.tr(), message: 'app.reviews.empty.message'.tr())),
              ]);
            }
            final q = normalize(query.trim());
            final shown = q.isEmpty ? reviews : reviews.where((p) => normalize('${p.author.displayName} ${p.description}').contains(q));
            return ListView(
              padding: _hPad.copyWith(top: formatHeight(WsDimens.eventCardGap), bottom: formatHeight(WsDimens.eventCardGap)),
              children: [
                if (summary != null) ...[summary, sh(WsDimens.eventCardGap)],
                for (final post in shown) ...[_ReviewTile(key: ValueKey(post.id), post: post), sh(WsDimens.eventCardGap)],
              ],
            );
          },
        );
  }
}

/// « 4,2 » et étoiles, « 86 avis », « +12 ce mois-ci » (masqué à 0), puis « Note de 4,2 ⭐ sur 86 avis ».
class _SummaryCard extends ConsumerWidget {
  final EstablishmentModel establishment;
  const _SummaryCard({required this.establishment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thisMonth = ref.watch(reviewsThisMonthProvider).value ?? 0;
    final rating = formatRating(establishment.rating);
    final count = '${establishment.reviewsCount}';
    return Container(
      padding: EdgeInsets.all(formatWidth(WsDimens.reviewPadding)),
      decoration: BoxDecoration(
        color: WsColor.postSurface,
        borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
        border: Border.all(color: WsColor.formCardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(rating, style: WsText.statValue),
          sw(WsDimens.reviewNameGap),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ProStars(establishment.rating),
              sh(4),
              Wrap(spacing: formatWidth(8), children: [
                Text('app.reviews.count'.tr(args: [count]), style: WsText.statLabel),
                if (thisMonth > 0) Text('app.reviews.this-month'.tr(args: ['$thisMonth']), style: WsText.formLink),
              ]),
            ]),
          ),
        ]),
        sh(WsDimens.reviewBodyGap),
        Text('app.reviews.summary'.tr(args: [rating, count]), style: WsText.bodySecondary),
      ]),
    );
  }
}

/// Une carte d'avis, sa date, ses actions et, s'il existe, le bloc « Votre réponse ».
class _ReviewTile extends ConsumerWidget {
  final PostModel post;
  const _ReviewTile({super.key, required this.post});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reply = ref.watch(reviewReplyProvider(post.id));
    final replied = reply.value;
    final premium = ref.watch(isPremiumProvider);
    return ProReviewCard(
      post: post,
      readMoreLabel: 'app.reviews.read-more'.tr(),
      footer: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (post.createdAt != null) Text(relativeTimeFr(post.createdAt!), style: WsText.commentTime),
          const Spacer(),
          // Pas de « Répondre » tant que la réponse n'est pas lue : un tap trop tôt en publierait une 2e.
          if (!reply.isLoading && replied == null) ...[
            // Répondre est un avantage Premium : un compte gratuit voit la modale « Abonnement requis » à la place de la feuille.
            _Action(
              label: 'app.reviews.reply'.tr(),
              onTap: () => premium ? showReviewReplySheet(context, post) : showPremiumRequired(context, messageKey: 'app.events.premium.reviews'),
            ),
            sw(16),
          ],
          _Action(label: 'app.reviews.report'.tr(), onTap: () => context.router.root.push(ReportRoute(postId: post.id))),
        ]),
        if (replied != null) ...[sh(WsDimens.reviewBodyGap), _ReplyBlock(text: replied.commentary)],
      ]),
    );
  }
}

class _Action extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Action({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) =>
      GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: Text(label, style: WsText.formLink));
}

/// « Votre réponse » sur fond vert pâle.
class _ReplyBlock extends StatelessWidget {
  final String text;
  const _ReplyBlock({required this.text});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(formatWidth(12)),
        decoration: BoxDecoration(color: WsColor.primaryLight, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('app.reviews.your-reply'.tr(), style: WsText.formLabel),
          sh(4),
          Text(text, style: WsText.bodySecondary),
        ]),
      );
}
