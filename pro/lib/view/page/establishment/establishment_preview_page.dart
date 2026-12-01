import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/view/widget/pro_review_card.dart';
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/util/opening_hours.dart';

/// « Aperçu — vue côté client » (p-096) : la fiche du professionnel rendue **telle que le client
/// la verra**, en plein écran, sans barre d'onglets. Ouverte par l'icône « œil » de l'en-tête.
///
/// Écran en LECTURE : le retour est le seul élément interactif. Partage et signalement sont retirés
/// de l'en-tête (le propriétaire se signalerait lui-même, et aucun lien public vers la fiche
/// n'existe). Le bouton « Voir les N vins » est dessiné inerte (`IgnorePointer`) : l'écran de la carte complète
/// n'existe pas, et le masquer ferait mentir l'aperçu sur ce que le client verra.
///
/// Données réelles, jamais le brouillon du formulaire : l'aperçu montre ce qui est EN BASE.
/// Deux champs dénormalisés sont délibérément ignorés — `openUntil` (calculé depuis
/// `openingHours`, cf. `OpeningHours.openUntilLabel`) et la distance de la maquette, qui dépend
/// de qui regarde et afficherait « 40 m » depuis le téléphone du propriétaire.
class EstablishmentPreviewPage extends ConsumerWidget {
  const EstablishmentPreviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fiche = ref.watch(myEstablishmentProvider);
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      // `SafeArea` retire le décalage du haut de la `MediaQuery` de son sous-arbre : sans lui
      // `WsHeroHeader`, qui l'ajoute lui-même, le compterait deux fois sous le bandeau.
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const _Banner(),
          Expanded(
            child: fiche.when(
              loading: () => const Center(child: CircularProgressIndicator(color: WsColor.primary)),
              error: (_, _) => _Nothing(
                icon: Iconsax.warning_2,
                title: 'app.establishment.error.title'.tr(),
                message: 'app.establishment.error.message'.tr(),
              ),
              data: (e) => e == null
                  ? _Nothing(
                      icon: Iconsax.shop,
                      title: 'app.establishment.preview.empty-title'.tr(),
                      message: 'app.establishment.preview.empty-message'.tr(),
                    )
                  : _Preview(e: e),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Bandeau vert plein écran. Seul bloc de l'écran qui n'existe pas côté client : il dit au
/// professionnel qu'il regarde une simulation.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        height: formatHeight(WsDimens.proPreviewBanner),
        color: WsColor.proPreviewBanner,
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(WsGlyphs.eye, size: formatWidth(WsDimens.proHeaderIcon), color: WsColor.white),
          sw(WsDimens.estMetaGap),
          Flexible(child: Text('app.establishment.preview.banner'.tr(), style: WsText.proPreviewBanner, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      );
}

/// Sous le bandeau : rien à prévisualiser, ou fiche illisible. Le retour reste accessible.
class _Nothing extends StatelessWidget {
  final IconData icon;
  final String title, message;
  const _Nothing({required this.icon, required this.title, required this.message});

  @override
  Widget build(BuildContext context) => Column(children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(icon: const Icon(WsGlyphs.chevronLeft, color: WsColor.navy), onPressed: () => Navigator.of(context).maybePop()),
        ),
        Expanded(child: WsEmptyState(icon: icon, title: title, message: message)),
      ]);
}

class _Preview extends ConsumerWidget {
  final EstablishmentModel e;
  const _Preview({required this.e});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    final promotion = _currentPromotion(ref.watch(myPromotionsProvider).valueOrNull ?? const []);
    final wines = ref.watch(myWinesProvider).valueOrNull ?? const <WineModel>[];
    final reviews = ref.watch(myReviewsProvider).valueOrNull ?? const <PostModel>[];
    final premium = ref.watch(isPremiumProvider);
    final founder = ref.watch(isFounderProvider);
    return CustomScrollView(slivers: [
      _header(context),
      SliverPadding(
        // reprise de la fiche client (14 sous l'image), aucune cote mesurable sur p-096.
        padding: hPad.copyWith(top: formatHeight(14), bottom: formatHeight(WsDimens.estSectionGap)),
        sliver: SliverList.list(children: [
          _identity(),
          // Badge à vie : il ne dépend pas de l'abonnement, qui peut avoir expiré. En direct (`isFounderProvider`) :
          // `e` est lue une fois, elle n'aurait le badge qu'à la relance de l'app.
          if (founder) ...[
            sh(WsDimens.estMetaGap),
            Align(alignment: Alignment.centerLeft, child: WsVipPill(label: 'app.premium.founder-badge'.tr())),
          ],
          sh(WsDimens.estMetaGap),
          _meta(),
          // Les tags sont un avantage Premium : la fiche client ne les montre pas à un compte gratuit, l'aperçu non plus.
          if (premium && e.tags.isNotEmpty) ...[
            sh(WsDimens.estMetaGap),
            Wrap(
              spacing: formatWidth(WsDimens.estTagGap),
              runSpacing: formatHeight(WsDimens.estTagRunGap),
              children: [for (final t in e.tags) WsChip(label: t)],
            ),
          ],
          if (e.description.isNotEmpty) ...[
            sh(WsDimens.estSectionGap),
            WsExpandableText(
              e.description,
              style: WsText.estDescription,
              linkStyle: WsText.estReadMore,
              readMoreLabel: 'app.establishment.preview.read-more'.tr(),
              maxLines: 3,
            ),
          ],
          // Masqué tant qu'aucune promotion n'est EN COURS : `promotionFor()` de `commun` rend
          // une promotion arbitraire (limit(1) sans tri), et les deux promotions du Barav sont
          // expirées — afficher « -30% » en septembre pour une offre close en juin serait faux.
          if (promotion != null) ...[
            sh(WsDimens.estSectionGap),
            WsPromoCard(title: promotion.title, validityLabel: promotion.validityLabel, badge: promotion.badge),
          ],
          sh(WsDimens.estSectionGap),
          _wines(wines, premium: premium),
          sh(WsDimens.estSectionGap),
          _reviews(reviews),
        ]),
      ),
    ]);
  }

  /// En-tête image de la fiche client, à l'identique : badge « Partenaire » posé en bas à gauche,
  /// retour actif, sans les boutons ronds de partage et de signalement.
  Widget _header(BuildContext context) => WsHeroHeader(
        imageUrl: e.thumbnailUrl,
        onBack: () => Navigator.of(context).maybePop(),
        // Statut administratif du back-office : jamais écrit par l'app pro, seulement rendu.
        badge: e.partner ? WsPartnerBadge(label: 'app.establishment.preview.partner'.tr()) : null,
      );

  /// Nom + « 4/5 » et cinq étoiles. **Toute la rangée disparaît sans avis** : cinq étoiles vides
  /// pour un établissement qui n'a jamais été noté est pire que ne rien afficher.
  Widget _identity() => Row(children: [
        Expanded(child: Text(e.name, style: WsText.estName, maxLines: 2, overflow: TextOverflow.ellipsis)),
        if (e.reviewsCount > 0) ...[
          sw(WsDimens.estBlockGap),
          Text('${e.rating.round()}/5', style: WsText.estHeaderRating),
          sw(WsDimens.estHeaderStarGap),
          WsStarRating(value: e.rating, size: WsDimens.estHeaderStar, gap: WsDimens.estHeaderStarGap),
        ],
      ]);

  /// Horaire calculé puis adresse. **Sans la distance** de la maquette : elle dépend de qui
  /// regarde. Chaque ligne se masque quand sa donnée manque.
  Widget _meta() {
    final until = OpeningHours.openUntilLabel(e.openingHours);
    final place = e.address.isNotEmpty ? e.address : e.city;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (until != null) _metaLine(WsGlyphs.clock, 'app.establishment.preview.open-until'.tr(namedArgs: {'time': until})),
      if (place.isNotEmpty) _metaLine(WsGlyphs.location, place),
    ]);
  }

  Widget _metaLine(IconData icon, String label) => Row(children: [
        Icon(icon, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.navy65),
        sw(WsDimens.estMetaGap),
        Expanded(child: Text(label, style: WsText.estMeta, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]);

  /// « La carte des vins » + compteur « 3 / 5 ». Le total est ce que voit le client : les entrées de la carte,
  /// plafonnées à `kFreeWineDisplay` (`myWinesProvider`).
  Widget _wines(List<WineModel> wines, {required bool premium}) {
    final shown = wines.take(kPreviewWines).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle(
        'app.establishment.preview.wines-title'.tr(),
        counter: wines.isEmpty ? null : Text('app.establishment.preview.wines-count'.tr(namedArgs: {'shown': '${shown.length}', 'total': '${wines.length}'}), style: WsText.estCounter, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      // Comme la fiche client : mention pour une fiche sans abonnement qui a au moins un vin.
      if (!premium && wines.isNotEmpty) ...[
        sh(WsDimens.estBlockGap),
        Text('app.establishment.preview.wines-notice'.tr(), style: WsText.estMeta),
      ],
      sh(WsDimens.estBlockGap),
      if (shown.isEmpty)
        Text('app.establishment.preview.wines-empty'.tr(), style: WsText.estMeta)
      else ...[
        for (final (i, w) in shown.indexed) ...[
          if (i > 0) sh(WsDimens.estBlockGap),
          WsWineRow(wine: w, price: _price(w), priceUnit: _priceUnit(w)),
        ],
        if (wines.length > shown.length) ...[
          sh(WsDimens.estBlockGap),
          IgnorePointer(
            child: Button(
              text: 'app.establishment.preview.wines-all'.tr(namedArgs: {'n': '${wines.length}'}),
              themeName: UiThemeKeys.buttonSecondary,
              height: formatHeight(WsDimens.estSecondaryButton),
              decoration: BoxDecoration(border: Border.all(color: WsColor.estSecondaryBorder), borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
              buttonTextStyle: WsText.publishButtonSecondary,
            ),
          ),
        ],
      ],
    ]);
  }

  /// « Avis » + « 4,2 ⭐ sur 88 avis », puis les dernières publications faites sur place.
  Widget _reviews(List<PostModel> reviews) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle(
          'app.establishment.preview.reviews-title'.tr(),
          counter: e.reviewsCount == 0
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(e.rating.toStringAsFixed(1).replaceAll('.', ','), style: WsText.estRating),
                  sw(WsDimens.estHeaderStarGap),
                  Icon(WsGlyphs.starRoundedFilled, size: formatWidth(WsDimens.estHeaderStar), color: WsColor.star),
                  sw(WsDimens.estHeaderStarGap),
                  Flexible(child: Text('app.establishment.preview.reviews-count'.tr(namedArgs: {'n': '${e.reviewsCount}'}), style: WsText.estCounter, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
        ),
        sh(WsDimens.estBlockGap),
        if (reviews.isEmpty)
          Text('app.establishment.preview.reviews-empty'.tr(), style: WsText.estMeta)
        else
          for (final (i, p) in reviews.indexed) ...[
            if (i > 0) sh(WsDimens.estBlockGap),
            // Pas d'`onAuthorTap` : l'aperçu ne navigue nulle part.
            ProReviewCard(post: p, readMoreLabel: 'app.establishment.preview.read-more'.tr()),
          ],
      ]);

  /// Titre de section + bloc de droite, les deux compressibles : un libellé long (texte mis à
  /// l'échelle, petit écran) se tronque au lieu de faire déborder la rangée.
  Widget _sectionTitle(String title, {Widget? counter}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(title, style: WsText.estSection, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (counter != null) Flexible(child: counter),
        ],
      );

  /// « 12 € » — montant seul, virgule décimale ; `null` si aucun prix n'est saisi.
  String? _price(WineModel w) {
    final v = w.glassPrice ?? w.bottlePrice;
    if (v == null) return null;
    return '${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2).replaceAll('.', ',')} €';
  }

  String? _priceUnit(WineModel w) {
    if (w.glassPrice != null) return 'app.establishment.preview.price-glass'.tr();
    if (w.bottlePrice != null) return 'app.establishment.preview.price-bottle'.tr();
    return null;
  }
}

/// La première promotion EN COURS, ou `null`. La liste arrive triée par expiration croissante :
/// la première active est donc celle qui se termine le plus tôt — l'offre du moment.
ProPromotion? _currentPromotion(List<ProPromotion> all, {DateTime? now}) {
  final at = now ?? DateTime.now();
  for (final p in all) {
    if (p.status(at) == PromoStatus.active) return p;
  }
  return null;
}
