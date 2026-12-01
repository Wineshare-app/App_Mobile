import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wineshare/consts/app_consts.dart';
import 'package:wineshare/models/article.dart';
import 'package:wineshare/provider/blog_provider.dart';
import 'package:wineshare/util/article_html.dart';
import 'package:wineshare/util/blog_labels.dart';

/// Cotes mesurées sur p-030, absentes de WsDimens (commun gelé) : image 230 dp moins la barre
/// d'état que l'en-tête ajoute lui-même, avatar de l'auteur.
const double _kHeroHeight = 200;
const double _kAuthorAvatar = 28;
/// Repli du corps : 7 lignes de texte + la ligne vide entre deux paragraphes (p-030).
const int _kCollapsedLines = 8;
const String _kEditorialAvatar = 'assets/images/app_logo.jpg';

/// Article du blog (p-030). Route racine, lecture invitée.
class ArticlePage extends ConsumerWidget {
  final String id;
  const ArticlePage({super.key, @PathParam('id') required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La liste reste montée sous le shell : pas de seconde lecture Firestore.
    // L'article est cherché parmi les 50 derniers chargés par la liste.
    final article = ref.watch(articlesProvider).whenData((all) => all.where((a) => a.id == id).firstOrNull);
    return article.when(
      loading: () => const _Shell(child: Center(child: CircularProgressIndicator())),
      error: (_, _) => _Shell(
        child: WsEmptyState(
          icon: Iconsax.warning_2,
          title: 'app.blog.error-title'.tr(),
          message: 'app.blog.error-message'.tr(),
          actionLabel: 'app.feed.retry'.tr(),
          onAction: () => ref.invalidate(articlesProvider),
        ),
      ),
      data: (a) => a == null
          ? _Shell(child: WsEmptyState(icon: WsGlyphs.documentText, title: 'app.blog.unavailable-title'.tr(), message: 'app.blog.unavailable-message'.tr()))
          : _Detail(article: a),
    );
  }
}

class _Shell extends StatelessWidget {
  final Widget child;
  const _Shell({required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            Align(alignment: Alignment.centerLeft, child: IconButton(icon: const Icon(WsGlyphs.chevronLeft, color: WsColor.navy), onPressed: () => context.router.pop())),
            Expanded(child: child),
          ]),
        ),
      );
}

class _Detail extends StatelessWidget {
  final Article article;
  const _Detail({required this.article});

  @override
  Widget build(BuildContext context) {
    final a = article;
    final spans = articleSpans(
      a.body,
      base: WsText.regular(14, color: WsColor.postDescription).copyWith(height: 1.5),
      strong: WsText.bold(14, color: WsColor.primaryFeed).copyWith(height: 1.5),
    );
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: CustomScrollView(slivers: [
        WsHeroHeader(
          imageUrl: a.image,
          expandedHeight: _kHeroHeight,
          onBack: () => context.router.pop(),
          actions: [WsHeroButton.share(onTap: _share)],
          condensed: Text(a.title, style: WsText.estName, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            formatWidth(WsDimens.hPadding),
            formatHeight(WsDimens.estSectionGap),
            formatWidth(WsDimens.hPadding),
            // Bord à bord (Android 15+, iOS) : la fin du texte ne doit pas finir sous la barre système.
            formatHeight(WsDimens.estSectionGap) + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverList.list(children: [
            if (a.category.isNotEmpty) ...[
              Align(alignment: Alignment.centerLeft, child: WsChip(label: a.category)),
              sh(WsDimens.estSectionGap),
            ],
            Text(a.title, style: WsText.display(22, color: WsColor.primaryFeed)),
            sh(WsDimens.estSectionGap),
            Row(children: [
              a.authorImage == null
                  ? ClipOval(child: Image.asset(_kEditorialAvatar, width: formatWidth(_kAuthorAvatar), height: formatWidth(_kAuthorAvatar), fit: BoxFit.cover))
                  : WsAvatar(url: a.authorImage, size: _kAuthorAvatar),
              sw(WsDimens.estBlockGap),
              Expanded(
                child: Text(
                  '${a.author} • ${BlogLabels.date(a.publishedAt)} • ${BlogLabels.readingTime(a.readingMinutes)}',
                  style: WsText.regular(12, color: WsColor.postDescription),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
            sh(20),
            _ArticleBody(spans: spans),
          ]),
        ),
      ]),
    );
  }

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(ShareParams(text: 'app.blog.share-text'.tr(namedArgs: {'title': article.title, 'url': '$kShareBaseUrl/blog/${article.id}'})));
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }
}

/// Corps replié à [_kCollapsedLines] lignes avec « … voir plus » en ligne ; un tap déplie tout.
/// Même calcul que `WsExpandableText` de commun, appliqué à des spans riches (gras vert).
class _ArticleBody extends HookWidget {
  final List<TextSpan> spans;
  const _ArticleBody({required this.spans});

  @override
  Widget build(BuildContext context) {
    final expanded = useState(false);
    final full = Text.rich(TextSpan(children: spans));
    if (expanded.value) return full;
    return LayoutBuilder(builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      // `TextDirection.ltr` est ambigu ici (celui d'intl, réexporté par core_kosmos, n'a pas ce membre).
      final dir = Directionality.of(context);
      // Même style racine que `Text.rich` (DefaultTextStyle fusionné) : sinon l'espacement des
      // lettres du thème élargit le rendu par rapport à la mesure, et le lien passe à la ligne.
      final root = DefaultTextStyle.of(context).style;
      final painter = TextPainter(text: TextSpan(style: root, children: spans), maxLines: _kCollapsedLines, textDirection: dir, textScaler: scaler)
        ..layout(maxWidth: constraints.maxWidth);
      if (!painter.didExceedMaxLines) {
        painter.dispose();
        return full;
      }
      final link = TextSpan(text: '… ${'app.blog.read-more'.tr()}', style: WsText.medium(14, color: WsColor.primaryFeed).copyWith(height: 1.5));
      final linkPainter = TextPainter(text: TextSpan(style: root, children: [link]), textDirection: dir, textScaler: scaler)..layout(maxWidth: constraints.maxWidth);
      // Point de départ : dernier caractère visible sur la dernière ligne, en laissant la place du lien.
      var cut = painter.getPositionForOffset(Offset(constraints.maxWidth - linkPainter.width, painter.height - 1)).offset;
      painter.dispose();
      linkPainter.dispose();
      // `getPositionForOffset` renvoie la limite de glyphe la plus PROCHE : le texte coupé peut
      // déborder d'un demi-glyphe et renvoyer le lien sur une 9ᵉ ligne. On recule jusqu'à ce que
      // texte + lien tiennent (1 ou 2 tours en pratique).
      bool fits(int n) {
        final probe = TextPainter(
          text: TextSpan(style: root, children: [...truncateSpans(spans, n), link]),
          maxLines: _kCollapsedLines,
          textDirection: dir,
          textScaler: scaler,
        )..layout(maxWidth: constraints.maxWidth);
        final ok = !probe.didExceedMaxLines;
        probe.dispose();
        return ok;
      }

      while (cut > 0 && !fits(cut)) {
        cut--;
      }
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => expanded.value = true,
        child: Text.rich(TextSpan(children: [...truncateSpans(spans, cut), link])),
      );
    });
  }
}
