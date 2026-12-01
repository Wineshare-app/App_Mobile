import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/view/page/explore/explore_dimens.dart';

/// Cartes d'Explorer (p-040 à p-045). Présentation seule : l'appelant passe des libellés déjà traduits.

BoxDecoration _cardDecoration([Color color = WsColor.postSurface]) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
      border: Border.all(color: WsColor.formCardBorder),
    );

/// Image réseau ou pavé neutre avec une icône.
class _Picture extends StatelessWidget {
  final String? url;
  final double? width, height;
  final IconData fallback;
  const _Picture(this.url, {this.width, this.height, this.fallback = Iconsax.shop});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: url == null
            ? ColoredBox(color: WsColor.surfaceMuted, child: Icon(fallback, color: WsColor.textMuted))
            : CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
      );
}

Widget _rating(double value) => WsRatingRow(value: value, starSize: WsDimens.tastingStar, starGap: WsDimens.tastingStarGap, valueStyle: WsText.tastingCity);

/// « Dernières dégustations » : photo, description sur 2 lignes, « 3/5 ★ ».
class ExploreTastingCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback? onTap;
  const ExploreTastingCard({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = post.description.trim().isNotEmpty ? post.description.trim() : post.establishment.name;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: formatWidth(ExploreDimens.carouselCard),
        clipBehavior: Clip.antiAlias,
        decoration: _cardDecoration(),
        // Hauteur imposée par le carrousel : la zone de texte prend le reste et la description, souple,
        // perd une ligne plutôt que de faire déborder la carte (polices réelles, texte agrandi).
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Picture(post.media.isEmpty ? null : post.media.first.previewUrl, width: double.infinity, height: formatHeight(ExploreDimens.carouselImage), fallback: Iconsax.gallery),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(formatWidth(WsDimens.tastingPadding)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Flexible(child: Text(text, style: WsText.tastingBody, maxLines: 2, overflow: TextOverflow.ellipsis)),
                if (post.rating > 0) ...[sh(WsDimens.statInnerGap), _rating(post.rating)],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// « Adresses incontournables » : photo, nom, note, description, 2 vignettes de sa carte des vins.
class ExplorePlaceCard extends StatelessWidget {
  final EstablishmentModel establishment;
  final List<String> thumbs;
  final VoidCallback? onTap;
  const ExplorePlaceCard({super.key, required this.establishment, this.thumbs = const [], this.onTap});

  @override
  Widget build(BuildContext context) {
    final e = establishment;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: formatWidth(ExploreDimens.carouselCard),
        clipBehavior: Clip.antiAlias,
        decoration: _cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Picture(e.thumbnailUrl, width: double.infinity, height: formatHeight(ExploreDimens.carouselImage)),
          // Même principe que la carte de dégustation : la description est la seule zone souple.
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(formatWidth(WsDimens.tastingPadding)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, style: WsText.tastingPlace, maxLines: 1, overflow: TextOverflow.ellipsis),
                sh(WsDimens.statInnerGap),
                _rating(e.rating),
                if (e.description.isNotEmpty) ...[
                  sh(WsDimens.statInnerGap),
                  Flexible(child: Text(e.description, style: WsText.tastingBody, maxLines: 2, overflow: TextOverflow.ellipsis)),
                ],
                if (thumbs.isNotEmpty) ...[
                  sh(WsDimens.estBlockGap),
                  // Deux cases carrées qui se partagent la largeur (64 pt sur la maquette) : des cotes fixes
                  // dépassaient de 2 pt la carte de 154 moins ses marges.
                  SizedBox(
                    height: formatWidth(ExploreDimens.placeThumb),
                    child: Row(children: [
                      for (var i = 0; i < 2; i++) ...[
                        if (i > 0) sw(ExploreDimens.placeThumbGap),
                        Expanded(
                          child: i < thumbs.length
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
                                  child: _Picture(thumbs[i], width: double.infinity, height: double.infinity, fallback: WsGlyphs.glass),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Carte établissement des résultats (p-043, maquettes « Etablissement recherche » 333 × 120) et du bas
/// de la carte géographique (p-044, sans tags) : vignette 96 alignée en haut ; à droite le nom (badge
/// « Partenaire » sur sa ligne), la note, l'épingle et la ligne de méta, puis 2 pastilles sur UNE
/// rangée : le type, puis le 1er tag.
/// Hauteur dictée par le contenu (≈ 120 à 1x), jamais figée.
class ExploreEstablishmentCard extends StatelessWidget {
  final EstablishmentModel establishment;
  /// « 1,2 km · Paris 3e » ou « 1,2 km · Ouvert jusqu'à 23h » ; ligne masquée si vide.
  final String meta;
  final String partnerLabel;
  /// Libellé traduit du type (« Bar à vin ») : 1re pastille. Vide = les 2 premiers tags.
  final String typeLabel;
  final bool showTags;
  /// Fond blanc opaque quand la carte est posée sur la carte géographique (p-044).
  final bool floating;
  final VoidCallback? onTap;
  const ExploreEstablishmentCard({
    super.key,
    required this.establishment,
    required this.meta,
    required this.partnerLabel,
    this.typeLabel = '',
    this.showTags = true,
    this.floating = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final e = establishment;
    // Tags réservés aux Premium : sans Premium, seul le type reste.
    final chips = showTags ? cardChips(typeLabel, e.premium ? e.tags : const []) : const <String>[];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(formatWidth(WsDimens.winePadding)),
        decoration: _cardDecoration(floating ? WsColor.surface : WsColor.postSurface),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
            child: _Picture(e.thumbnailUrl, width: formatWidth(ExploreDimens.resultThumb), height: formatWidth(ExploreDimens.resultThumb)),
          ),
          sw(ExploreDimens.resultTextGap),
          Expanded(
            // `min` : la carte prend la hauteur de son contenu, y compris posée sur la carte géographique.
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(e.name, style: WsText.display(ExploreDimens.resultName, color: WsColor.navy), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (e.partner) ...[
                  sw(WsDimens.estBlockGap),
                  // Réduit plutôt que de déborder quand le texte est agrandi.
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: WsPartnerBadge(label: partnerLabel))),
                ],
              ]),
              sh(ExploreDimens.resultRowGap),
              _rating(e.rating),
              if (meta.isNotEmpty) ...[
                sh(ExploreDimens.resultRowGap),
                Row(children: [
                  Icon(WsGlyphs.location, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.navy65),
                  sw(WsDimens.estMetaGap),
                  Expanded(child: Text(meta, style: WsText.estMeta, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
              ],
              if (chips.isNotEmpty) ...[
                sh(WsDimens.estBlockGap),
                _TagRow(tags: chips),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Deux tags au plus sur une seule rangée : le 1er garde au plus 60 % de la largeur, le 2e prend le
/// reste et se coupe (ellipse) s'il ne tient pas. Jamais de retour à la ligne.
class _TagRow extends StatelessWidget {
  final List<String> tags;
  const _TagRow({required this.tags});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => Row(children: [
          ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * ExploreDimens.firstTagShare), child: _Tag(tags.first)),
          if (tags.length > 1) ...[
            sw(WsDimens.evChipGap),
            Flexible(child: _Tag(tags[1])),
          ],
        ]),
      );
}

/// Pastille des résultats : les jetons de `WsChip` (fond `estChipBg`, texte `estTag`, marge
/// `estChipPadding`), mais la hauteur d'un tag DANS une carte (23 pour Explorer ; `WsChip`
/// fait 29,5) et une coupe par ellipse au lieu d'un retour à la ligne.
class _Tag extends StatelessWidget {
  final String label;
  const _Tag(this.label);

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(WsDimens.eventCategoryTag),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estChipPadding)),
        decoration: BoxDecoration(color: WsColor.estChipBg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Center(
          widthFactor: 1,
          child: Text(label, style: WsText.estTag, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis),
        ),
      );
}

/// Carte vin des résultats (p-042) : même composition que `WsWineRow`, plus le pied
/// « Disponible chez … ».
class ExploreWineCard extends StatelessWidget {
  final WineOffer offer;
  final String? price, priceUnit;
  final String availableAt;
  final VoidCallback? onTap;
  const ExploreWineCard({super.key, required this.offer, this.price, this.priceUnit, required this.availableAt, this.onTap});

  @override
  Widget build(BuildContext context) {
    final wine = offer.wine;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(formatWidth(WsDimens.winePadding)),
        decoration: _cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(r(WsDimens.formThumbRadius)),
              child: _Picture(wine.image ?? offer.shown.place.e.thumbnailUrl, width: formatWidth(WsDimens.wineThumbWidth), height: formatHeight(WsDimens.wineThumb), fallback: WsGlyphs.glass),
            ),
            sw(WsDimens.wineTextGap),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(wine.name, style: WsText.wineName, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (wine.origin.isNotEmpty) ...[
                  sh(4),
                  Text(wine.origin, style: WsText.wineOrigin, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
                if (price != null) ...[
                  sh(WsDimens.estBlockGap),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Flexible(child: Text(price!, style: WsText.winePrice, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (priceUnit != null) ...[
                        sw(4),
                        Flexible(child: Text(priceUnit!, style: WsText.winePriceUnit, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                    ]),
                  ),
                ],
              ]),
            ),
          ]),
          sh(WsDimens.estBlockGap),
          Row(children: [
            Icon(WsGlyphs.documentText, size: formatWidth(ExploreDimens.footerIcon), color: WsColor.primaryFeed),
            sw(ExploreDimens.footerGap),
            Expanded(child: Text(availableAt, style: WsText.estTag, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ]),
      ),
    );
  }
}

/// Bannière « Nos promotions du moment à {ville} » (p-040).
class ExplorePromoBanner extends StatelessWidget {
  final String? imageUrl;
  final String title;
  /// « à » ; la ville suit, en jaune. Ligne masquée si [city] est null.
  final String cityPrefix;
  final String? city;
  final String? subtitle;
  final VoidCallback? onTap;
  const ExplorePromoBanner({super.key, this.imageUrl, required this.title, required this.cityPrefix, this.city, this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    final titleStyle = WsText.promoTitle;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (imageUrl != null) _Picture(imageUrl, height: formatHeight(ExploreDimens.bannerImage), fallback: Iconsax.discount_shape),
          Container(
            color: WsColor.primaryFeed,
            padding: EdgeInsets.symmetric(horizontal: formatWidth(ExploreDimens.bannerPadding), vertical: formatHeight(ExploreDimens.bannerPaddingV)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: titleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (city != null)
                    Text.rich(
                      TextSpan(text: cityPrefix, style: titleStyle, children: [TextSpan(text: city, style: titleStyle.copyWith(color: WsColor.star))]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (subtitle != null) ...[
                    sh(4),
                    Text(subtitle!, style: WsText.regular(11, color: WsColor.white70), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ]),
              ),
              Icon(WsGlyphs.chevronRight, size: formatWidth(ExploreDimens.bannerChevron), color: WsColor.white),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Bascule « Liste / Carte » (p-042, p-044). [floating] = fond blanc posé sur la carte.
class ExploreViewToggle extends StatelessWidget {
  final bool map;
  final ValueChanged<bool> onChanged;
  final String listLabel, mapLabel;
  final bool floating;
  const ExploreViewToggle({super.key, required this.map, required this.onChanged, required this.listLabel, required this.mapLabel, this.floating = false});

  Widget _segment(bool selected, IconData icon, String label, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: formatWidth(ExploreDimens.toggleSegment),
          decoration: BoxDecoration(color: selected ? WsColor.primaryFeed : null, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: formatWidth(ExploreDimens.toggleIcon), color: selected ? WsColor.white : WsColor.navy65),
            sw(ExploreDimens.toggleIconGap),
            Flexible(
              child: Text(label,
                  style: selected ? WsText.semiBold(13, color: WsColor.white) : WsText.medium(13, color: WsColor.navy65), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(ExploreDimens.toggleHeight),
        padding: EdgeInsets.all(formatWidth(ExploreDimens.toggleInset)),
        decoration: BoxDecoration(color: floating ? WsColor.surface : WsColor.estChipBg, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _segment(!map, WsGlyphs.category, listLabel, () => onChanged(false)),
          _segment(map, WsGlyphs.mapFolded, mapLabel, () => onChanged(true)),
        ]),
      );
}

/// Pastille rouge d'une promotion (« -30% », « 2+1 ») — p-045 / p-046.
class ExploreRedPill extends StatelessWidget {
  final String text;
  const ExploreRedPill(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(ExploreDimens.redPill),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(ExploreDimens.redPillPadding)),
        decoration: BoxDecoration(color: WsColor.badgeRed, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
        child: Center(widthFactor: 1, child: Text(text, style: WsText.bold(13, color: WsColor.white))),
      );
}
