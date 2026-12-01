import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/models/article.dart';
import 'package:wineshare/provider/blog_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/blog_labels.dart';

/// Hauteur de l'image de carte, mesurée sur p-029 (absente de WsDimens, commun gelé).
const double _kCardImage = 160;
const double _kCardChipInset = 10;

/// Page « Blog » (p-029), ouverte depuis Explorer : articles publiés, du plus récent au plus ancien.
class BlogPage extends HookConsumerWidget {
  const BlogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    // Filtre actif (`null` = « Tous »).
    final selected = useState<String?>(null);
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'app.tabs.blog'.tr(), titleStyle: WsText.feedTitle),
          sh(WsDimens.evSectionGap),
          Expanded(
            child: ref.watch(articlesProvider).when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, _) => WsEmptyState(
                    icon: Iconsax.warning_2,
                    title: 'app.blog.error-title'.tr(),
                    message: 'app.blog.error-message'.tr(),
                    actionLabel: 'app.feed.retry'.tr(),
                    onAction: () => ref.invalidate(articlesProvider),
                  ),
                  data: (all) {
                    final values = ({for (final a in all) ...a.filterValues}.toList()..sort((a, b) => normalize(a).compareTo(normalize(b))));
                    final showChips = values.length >= 2;
                    // Valeur disparue après un rechargement : retour à « Tous », état effacé.
                    final active = values.contains(selected.value) ? selected.value : null;
                    if (selected.value != null && active == null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (context.mounted) selected.value = null;
                      });
                    }
                    final articles = active == null ? all : [for (final a in all) if (a.filterValues.contains(active)) a];
                    return articles.isEmpty
                      // Hors ligne, `get()` renvoie le cache vide sans erreur : l'état vide doit pouvoir relancer.
                      ? WsEmptyState(
                          icon: WsGlyphs.documentText,
                          title: 'app.blog.empty-title'.tr(),
                          message: 'app.blog.empty-message'.tr(),
                          actionLabel: 'app.feed.retry'.tr(),
                          onAction: () => ref.invalidate(articlesProvider),
                        )
                      : Column(children: [
                          if (showChips) ...[
                            _TagChips(padding: hPad, values: values, active: active, onPick: (v) => selected.value = v),
                            sh(WsDimens.evSectionGap),
                          ],
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: () async {
                                // L'échec est déjà rendu par l'état erreur du provider ; le relancer ici
                                // en ferait une erreur asynchrone non gérée (RefreshIndicator ne l'écoute pas).
                                ref.invalidate(articlesProvider);
                                try {
                                  await ref.read(articlesProvider.future);
                                } catch (_) {}
                              },
                              child: ListView.separated(
                                padding: hPad.copyWith(bottom: formatHeight(WsDimens.tabBarHeight)),
                                itemCount: articles.length,
                                separatorBuilder: (_, _) => sh(WsDimens.eventCardGap),
                                itemBuilder: (context, i) => _ArticleCard(key: ValueKey('article-card-${articles[i].id}'), article: articles[i]),
                              ),
                            ),
                          ),
                        ]);
                  },
                ),
          ),
        ]),
      ),
    );
  }
}

/// Rangée de pastilles de filtre : « Tous » puis [values] ; retaper la pastille active revient à « Tous ».
class _TagChips extends StatelessWidget {
  final EdgeInsets padding;
  final List<String> values;
  final String? active;
  final ValueChanged<String?> onPick;
  const _TagChips({required this.padding, required this.values, required this.active, required this.onPick});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: formatHeight(WsDimens.chipHeight),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: padding,
          itemCount: values.length + 1,
          separatorBuilder: (_, _) => sw(WsDimens.evChipGap),
          itemBuilder: (context, i) {
            final value = i == 0 ? null : values[i - 1];
            return WsChip(
              label: value ?? 'app.blog.all'.tr(),
              selected: active == value,
              onTap: () => onPick(value == active ? null : value),
            );
          },
        ),
      );
}

/// Carte d'article (p-029) : image + pastille de catégorie, titre vert, chapeau, temps de lecture et date.
class _ArticleCard extends StatelessWidget {
  final Article article;
  const _ArticleCard({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final a = article;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.router.root.push(ArticleRoute(id: a.id)),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: WsColor.postSurface,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.evCardBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            SizedBox(
              height: formatHeight(_kCardImage),
              width: double.infinity,
              child: a.image == null
                  ? const _ImagePlaceholder()
                  : CachedNetworkImage(imageUrl: a.image!, fit: BoxFit.cover, errorWidget: (_, _, _) => const _ImagePlaceholder()),
            ),
            if (a.category.isNotEmpty)
              Positioned(top: formatHeight(_kCardChipInset), right: formatWidth(_kCardChipInset), child: _ImageChip(label: a.category)),
          ]),
          Padding(
            padding: EdgeInsets.all(formatWidth(WsDimens.eventCardPadding)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.title, style: WsText.display(17, color: WsColor.primaryFeed), maxLines: 2, overflow: TextOverflow.ellipsis),
              if (a.excerpt.isNotEmpty) ...[
                sh(6),
                Text(a.excerpt, style: WsText.regular(13, color: WsColor.postDescription).copyWith(height: 1.25), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              sh(12),
              Row(children: [
                Icon(WsGlyphs.clock, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.postDescription),
                sw(4),
                Expanded(
                  child: Text(
                    '${BlogLabels.readingTime(a.readingMinutes)} • ${BlogLabels.date(a.publishedAt)}',
                    style: WsText.eventMeta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(color: WsColor.surfaceMuted, child: Center(child: Icon(WsGlyphs.documentText, color: WsColor.textMuted)));
}

/// Pastille posée sur l'image : fond blanc translucide, texte vert (p-029).
class _ImageChip extends StatelessWidget {
  final String label;
  const _ImageChip({required this.label});

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(WsDimens.chipHeight),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estChipPadding)),
        decoration: BoxDecoration(color: WsColor.playBg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Center(widthFactor: 1, child: Text(label, style: WsText.estTag)),
      );
}
