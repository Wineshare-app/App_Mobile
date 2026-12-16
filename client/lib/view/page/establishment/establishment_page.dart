import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:share_plus/share_plus.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wineshare/consts/app_consts.dart';
import 'package:wineshare/controller/ws_tchat_controller.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/opening_hours.dart';
import 'package:wineshare/util/maps_links.dart';
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/view/page/report/report_page.dart';
import 'package:wineshare/view/widget/event_map_card.dart';
import 'package:wineshare/view/widget/secondary_outline_button.dart';

enum _EstablishmentMore { report }

/// Fiche établissement (Figma 477:8714 ouverte / 477:9005 fermée, U4.5). Route racine, lecture invitée.
/// Les champs éditoriaux (tags, description, horaires, contact) et la carte des vins viennent de
/// Firestore tel que le seed les écrit ; ils seront saisis par l'app pro. Chaque bloc se masque s'il est vide.
class EstablishmentPage extends ConsumerWidget {
  final String id;
  const EstablishmentPage({super.key, @PathParam('id') required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(establishmentDetailProvider(id));
    return detail.when(
      loading: () => const _Shell(child: Center(child: CircularProgressIndicator())),
      error: (_, _) => _Shell(
        child: WsEmptyState(
          icon: Iconsax.warning_2,
          title: 'app.establishment.error-title'.tr(),
          message: 'app.establishment.error-message'.tr(),
          actionLabel: 'app.feed.retry'.tr(),
          onAction: () => ref.invalidate(establishmentDetailProvider(id)),
        ),
      ),
      data: (d) => d == null
          ? _Shell(child: WsEmptyState(icon: Iconsax.shop_remove, title: 'app.establishment.unavailable-title'.tr(), message: 'app.establishment.unavailable-message'.tr()))
          : _Detail(detail: d),
    );
  }
}

/// Écran nu (chargement / erreur) : même fond et un retour, sans en-tête image.
class _Shell extends StatelessWidget {
  final Widget child;
  const _Shell({required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(icon: const Icon(WsGlyphs.chevronLeft, color: WsColor.navy), onPressed: () => context.router.pop()),
            ),
            Expanded(child: child),
          ]),
        ),
      );
}

class _Detail extends HookConsumerWidget {
  final EstablishmentDetail detail;
  const _Detail({required this.detail});

  EstablishmentModel get e => detail.establishment;

  /// Horaires hebdomadaires saisis par le pro ; absents des fiches importées.
  bool get _hasHours => e.openingHours.values.any((d) => d is Map);

  /// « Ouvert jusqu'à 22h » ou « Fermé actuellement », calculé depuis `openingHours`. Sans eux, l'ancien texte libre
  /// `openUntil` du back-office ; vide si la fiche n'a ni l'un ni l'autre.
  String get _openStatus {
    final until = _hasHours ? OpeningHours.openUntilLabel(e.openingHours) : (e.openUntil.isEmpty ? null : e.openUntil);
    if (until != null) return 'app.establishment.open-until'.tr(namedArgs: {'time': until});
    return _hasHours ? 'app.establishment.hours.closed-now'.tr() : '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.read(statsRecorderProvider);
    // Mesure d'audience (spec statistiques pro §5) : une fois par fiche montée, et le recorder
    // dédoublonne en plus sur la session.
    useEffect(() {
      stats.record(StatMetric.profileView, e.id);
      final promo = detail.promotion;
      if (promo != null) stats.record(StatMetric.promoView, promo.id);
      return null;
    }, [e.id]);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: CustomScrollView(slivers: [
        _header(context, ref, stats),
        SliverPadding(
          // Sans barre basse (aucun moyen de contact), le contenu finit sous l'indicateur d'accueil / la navigation par gestes : on ajoute l'inset.
          padding: hPad.copyWith(top: formatHeight(14), bottom: formatHeight(WsDimens.estSectionGap) + (_hasContact ? 0 : MediaQuery.paddingOf(context).bottom)),
          sliver: SliverList.list(children: [
            _identity(),
            sh(WsDimens.estMetaGap),
            _meta(),
            // Carte + bouton « S'y rendre » : ouvrent l'itinéraire dans l'app de cartes du téléphone.
            if (_hasPosition || e.address.isNotEmpty) ...[
              sh(WsDimens.estSectionGap),
              EventMapCard(position: _hasPosition ? (e.lat!, e.lng!) : null, premium: e.premium, onTap: () => _openMaps(stats)),
              sh(WsDimens.estBlockGap),
              SecondaryOutlineButton(text: 'app.feed.go'.tr(), onTap: () => _openMaps(stats)),
            ],
            // Les tags sont un avantage Premium : un établissement non Premium n'en montre aucun (ils restent stockés).
            if (e.premium && e.tags.isNotEmpty) ...[
              sh(WsDimens.estMetaGap),
              Wrap(
                spacing: formatWidth(WsDimens.estTagGap),
                runSpacing: formatHeight(WsDimens.estTagRunGap),
                children: [for (final t in e.tags) WsChip(label: t)],
              ),
            ],
            if (e.description.isNotEmpty) ...[
              sh(WsDimens.estSectionGap),
              WsExpandableText(e.description, style: WsText.estDescription, linkStyle: WsText.estReadMore, readMoreLabel: 'app.establishment.read-more'.tr(), maxLines: 3),
            ],
            if (_hasHours) ...[
              sh(WsDimens.estSectionGap),
              _hours(),
            ],
            if (detail.promotion != null) ...[
              sh(WsDimens.estSectionGap),
              _promo(context, detail.promotion!),
            ],
            sh(WsDimens.estSectionGap),
            _wines(context),
            sh(WsDimens.estSectionGap),
            _reviews(context),
          ]),
        ),
      ]),
      // Contacter (appel, e-mail) est ouvert à toutes les fiches : la barre ne contient que ce bouton,
      // elle disparaît quand l'établissement n'a renseigné ni e-mail ni téléphone.
      bottomNavigationBar: _hasContact ? _bottomBar(context, ref, stats) : null,
    );
  }

  // ---- En-tête : image repliable partagée avec la fiche événement (WsHeroHeader).
  Widget _header(BuildContext context, WidgetRef ref, StatsRecorder stats) => WsHeroHeader(
        imageUrl: e.thumbnailUrl,
        onBack: () => context.router.pop(),
        badge: _badges(context),
        actions: [
          WsHeroButton.share(onTap: () => _share(stats)),
          if (e.premium && canMessageOwner(e.ownerUid, ref.watch(userProvider.select((u) => u.user?.id))))
            WsHeroButton(icon: WsGlyphs.message, onTap: () => _message(context, ref)),
          WsHeroButton.more(onTap: () => _more(context)),
        ],
        condensed: _condensed(),
      );

  /// Pastilles de l'image : « Partenaire » et/ou « Établissement fondateur » (à vie, Premium ou non), côte à côte.
  /// Le Stack du header ne borne pas la largeur : à deux, un FittedBox les réduit au lieu de déborder.
  Widget? _badges(BuildContext context) {
    final badges = [
      if (e.partner) WsPartnerBadge(label: 'app.establishment.partner'.tr()),
      if (e.founder) WsPartnerBadge(label: 'app.establishment.founder'.tr()),
    ];
    if (badges.length < 2) return badges.firstOrNull;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 2 * formatWidth(WsDimens.estPartnerBadgeInset)),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(mainAxisSize: MainAxisSize.min, children: [badges[0], sw(WsDimens.estBlockGap), badges[1]]),
      ),
    );
  }

  /// Bloc de la barre repliée : nom, puis ville · distance · horaires, étoiles à droite (Figma 477:9023).
  /// FittedBox : à forte mise à l'échelle du texte, les deux lignes dépassaient la barre de 63
  /// et bavaient sur le contenu ; elles se réduisent au lieu de déborder.
  Widget _condensed() => Row(children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: WsText.estName, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(_placeLine(), style: WsText.estMeta, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
        sw(WsDimens.estBlockGap),
        WsStarRating(value: e.rating, size: WsDimens.estAppBarStar, gap: WsDimens.estAppBarStarGap),
      ]);

  /// « Le Barav » + note et étoiles (Figma 477:8744).
  Widget _identity() => Row(children: [
        Expanded(child: Text(e.name, style: WsText.estName, maxLines: 2, overflow: TextOverflow.ellipsis)),
        sw(WsDimens.estBlockGap),
        if (e.reviewsCount > 0) ...[
          Text('${e.rating.round()}/5', style: WsText.estHeaderRating),
          sw(WsDimens.estHeaderStarGap),
        ],
        WsStarRating(value: e.rating, size: WsDimens.estHeaderStar, gap: WsDimens.estHeaderStarGap),
      ]);

  /// Horaires puis adresse · distance (Figma 477:8754).
  Widget _meta() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_openStatus.isNotEmpty) _metaLine(WsGlyphs.clock, _openStatus),
        if (_addressLine().isNotEmpty) _metaLine(WsGlyphs.location, _addressLine()),
      ]);

  Widget _hours() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('app.establishment.hours.title'.tr(), ''),
        sh(WsDimens.estBlockGap),
        for (final day in kOpeningHoursDays)
          Padding(
            padding: EdgeInsets.only(bottom: formatHeight(WsDimens.estMetaGap)),
            child: Row(children: [
              Expanded(child: Text('app.establishment.days.$day'.tr(), style: WsText.estMeta)),
              Text(OpeningHours.formatRange(e.openingHours[day], closedLabel: 'app.establishment.hours.closed'.tr()), style: WsText.estMeta),
            ]),
          ),
      ]);

  Widget _metaLine(IconData icon, String label) => Row(children: [
        Icon(icon, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.navy65),
        sw(WsDimens.estMetaGap),
        Expanded(child: Text(label, style: WsText.estMeta, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]);

  /// Offre en cours. Le calque Figma s'appelle « Créez un compte » mais le rendu affiche
  /// le titre de l'offre : pas de mur invité ici (aucune maquette ne le prouve).
  Widget _promo(BuildContext context, PromotionModel p) => WsPromoCard(
        title: p.title,
        validityLabel: p.validityLabel,
        badge: p.badge,
        onTap: () => context.router.root.push(PromotionRoute(id: p.id)),
      );

  // ---- « La carte des vins » : aperçu de 3 lignes + « Voir les N vins » (Figma 477:8796).
  Widget _wines(BuildContext context) {
    final total = detail.wines.length;
    final shown = detail.wines.take(kEstablishmentWinePreview).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle(
        'app.establishment.wines-title'.tr(),
        total == 0 ? '' : 'app.establishment.wines-count'.tr(namedArgs: {'shown': '${shown.length}', 'total': '$total'}),
      ),
      if (!e.premium && total > 0) ...[
        sh(WsDimens.estBlockGap),
        Text('app.establishment.wines-notice'.tr(), style: WsText.estMeta),
      ],
      sh(WsDimens.estBlockGap),
      if (shown.isEmpty)
        Text('app.establishment.wines-empty'.tr(), style: WsText.estMeta)
      else ...[
        for (final (i, w) in shown.indexed) ...[
          if (i > 0) sh(WsDimens.estBlockGap),
          WsWineRow(wine: w, price: _price(w), priceUnit: _priceUnit(w)),
        ],
        if (total > shown.length) ...[
          sh(WsDimens.estBlockGap),
          SecondaryOutlineButton(
            text: 'app.establishment.wines-all'.tr(namedArgs: {'n': '$total'}),
            onTap: () => context.router.root.push(WineListRoute(id: e.id)),
          ),
        ],
      ],
    ]);
  }

  // ---- « Avis » : note moyenne + les dernières publications faites sur place (Figma 477:8808).
  Widget _reviews(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle(
          'app.establishment.reviews-title'.tr(),
          '',
          trailing: e.reviewsCount == 0
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(_rating(), style: WsText.estRating),
                  sw(WsDimens.estHeaderStarGap),
                  Icon(WsGlyphs.starRoundedFilled, size: formatWidth(WsDimens.estHeaderStar), color: WsColor.star),
                  sw(WsDimens.estHeaderStarGap),
                  Flexible(child: Text('app.establishment.reviews-count'.tr(namedArgs: {'n': '${e.reviewsCount}'}), style: WsText.estCounter, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
        ),
        sh(WsDimens.estBlockGap),
        if (detail.reviews.isEmpty)
          Text('app.establishment.reviews-empty'.tr(), style: WsText.estMeta)
        else
          for (final (i, p) in detail.reviews.indexed) ...[
            if (i > 0) sh(WsDimens.estBlockGap),
            WsReviewCard(post: p, readMoreLabel: 'app.establishment.read-more'.tr(), onAuthorTap: () => context.router.root.push(UserProfileRoute(uid: p.authorId, author: p.author))),
          ],
      ]);

  /// Titre de section + compteur à droite. Les deux côtés sont `Flexible` : un libellé long
  /// (texte mis à l'échelle, petit écran) se tronque au lieu de faire déborder la rangée.
  Widget _sectionTitle(String title, String counter, {Widget? trailing}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(title, style: WsText.estSection, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (trailing != null)
            Flexible(child: trailing)
          else if (counter.isNotEmpty)
            Flexible(child: Text(counter, style: WsText.estCounter, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      );

  /// Bandeau bas « Contacter » (Figma 477:8843 ; le bouton « Noter » y est masqué dans toutes les frames).
  Widget _bottomBar(BuildContext context, WidgetRef ref, StatsRecorder stats) => Container(
        decoration: const BoxDecoration(
          color: WsColor.white,
          boxShadow: [BoxShadow(color: WsColor.bottomBarShadow, blurRadius: 12, offset: Offset(0, -4))],
        ),
        padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBottomBarPaddingTop), formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBottomBarPaddingTop)),
        child: SafeArea(
          top: false,
          child: Button(
            text: 'app.establishment.contact'.tr(),
            themeName: UiThemeKeys.buttonPrimary,
            height: formatHeight(WsDimens.publishButtonHeight),
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            buttonTextStyle: WsText.publishButton,
            onTap: () => _contact(context, ref, stats),
          ),
        ),
      );

  // ---- Actions

  bool get _hasPosition => e.lat != null && e.lng != null;

  /// Itinéraire vers l'établissement : sur ses coordonnées, sinon sur son adresse. Un itinéraire n'est compté que si
  /// l'app de cartes (ou le navigateur) s'est réellement ouverte.
  Future<void> _openMaps(StatsRecorder stats) async {
    final destination = _hasPosition ? '${e.lat},${e.lng}' : [e.name, e.address, e.city].where((p) => p.isNotEmpty).join(', ');
    if (destination.isEmpty) return;
    try {
      final uri = directionsUri(destination);
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        stats.record(StatMetric.directions, e.id);
      } else {
        EasyLoading.showError('app.feed.action-failed'.tr());
      }
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }

  bool get _hasContact => (e.contactEmail ?? '').isNotEmpty || (e.contactPhone ?? '').isNotEmpty;

  /// « Contacter par » (Figma 477:9192) : mail et/ou téléphone selon ce que l'établissement a renseigné.
  Future<void> _contact(BuildContext context, WidgetRef ref, StatsRecorder stats) async {
    final mail = e.contactEmail, phone = e.contactPhone;
    final hasMail = mail != null && mail.isNotEmpty, hasPhone = phone != null && phone.isNotEmpty;
    // showWsChoiceDialog rend exactement la maquette (pastille 56, titre, texte, 2 boutons)
    // et distingue l'abandon (null) du choix « Mail » (false) : fermer le voile ne doit rien lancer.
    final phoneChosen = await showWsChoiceDialog(
      context,
      icon: WsGlyphs.message,
      title: 'app.establishment.contact-title'.tr(),
      message: 'app.establishment.contact-message'.tr(),
      confirmLabel: hasPhone ? 'app.establishment.contact-phone'.tr() : 'app.establishment.contact-mail'.tr(),
      cancelLabel: hasPhone && hasMail ? 'app.establishment.contact-mail'.tr() : null,
      // Le message privé reste réservé aux fiches Premium, comme l'icône ✉ de l'en-tête.
      extraLabel: e.premium && canMessageOwner(e.ownerUid, ref.read(userProvider).user?.id) ? 'app.establishment.contact-private-message'.tr() : null,
      onExtra: () => _message(context, ref),
    );
    if (phoneChosen == null) return;
    // Un seul moyen de contact : le bouton unique porte ce moyen, quel qu'il soit.
    final uri = phoneChosen && hasPhone ? Uri.parse('tel:$phone') : (hasMail ? Uri.parse('mailto:$mail') : null);
    if (uri == null) return;
    try {
      // Un clic = une app d'appel ou de mail réellement ouverte ; abandon et échec ne comptent pas.
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) stats.record(StatMetric.click, e.id);
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }

  /// ✉ (spec messagerie §4) : conversation avec le propriétaire de la fiche. Le package la crée au
  /// besoin (id `uidA_uidB`) puis pousse `app/tchat/{id}` ; la modale « Contacter » ne change pas.
  Future<void> _message(BuildContext context, WidgetRef ref) async {
    if (!await requireLogin(context) || !context.mounted) return;
    final me = FirebaseAuth.instance.currentUser!.uid;
    if (!canMessageOwner(e.ownerUid, me)) return;
    final opened = await WsTchatController().openOTOchat(context, ref, me, e.ownerUid!);
    if (!opened) EasyLoading.showError('app.establishment.message-failed'.tr());
  }

  /// « ⋯ » → « Que souhaitez-vous faire ? » (Figma 477:8995) : signalement de l'établissement (477:9414).
  Future<void> _more(BuildContext context) async {
    if (!await requireLogin(context) || !context.mounted) return;
    final choice = await showWsActionSheet<_EstablishmentMore>(context, title: 'app.establishment.actions.title'.tr(), actions: [
      WsSheetAction(label: 'app.establishment.actions.report'.tr(), value: _EstablishmentMore.report, destructive: true),
    ]);
    if (choice == null || !context.mounted) return;
    context.router.root.push(ReportRoute(
      objectRef: FirebaseFirestore.instance.collection(FsCollections.establishments).doc(e.id),
      kind: ReportKind.establishment,
    ));
  }

  // ---- Libellés

  /// « 4,2 » — virgule décimale (fr), sans décimale inutile.
  String _rating() => e.rating.toStringAsFixed(1).replaceAll('.', ',');

  /// « 6 rue Charles-François Dupuis, Paris 3e · 1,2 km »
  String _addressLine() {
    final place = e.address.isNotEmpty ? e.address : e.city;
    final d = detail.distanceMeters;
    return [if (place.isNotEmpty) place, if (d != null) formatDistance(d)].join(' · ');
  }

  /// « Paris 3e · 1,2 km · Ouvert jusqu'à 22h » — barre repliée.
  String _placeLine() => [
        if (e.city.isNotEmpty) e.city,
        if (detail.distanceMeters != null) formatDistance(detail.distanceMeters!),
        if (_openStatus.isNotEmpty) _openStatus,
      ].join(' · ');

  /// « 12 € » — montant seul, virgule décimale (fr) ; `null` si l'établissement n'a pas saisi de prix.
  String? _price(WineModel w) {
    final v = w.glassPrice ?? w.bottlePrice;
    if (v == null) return null;
    return '${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2).replaceAll('.', ',')} €';
  }

  /// « / le verre » ou « / la bouteille », affiché en atténué à côté du montant.
  String? _priceUnit(WineModel w) {
    if (w.glassPrice != null) return 'app.establishment.price-glass'.tr();
    if (w.bottlePrice != null) return 'app.establishment.price-bottle'.tr();
    return null;
  }

  /// Partage de la fiche (bouton rond sur l'image).
  Future<void> _share(StatsRecorder stats) async {
    try {
      final result = await SharePlus.instance.share(ShareParams(text: 'app.establishment.share-text'.tr(namedArgs: {'place': e.name, 'url': '$kShareBaseUrl/establishments/${e.id}'})));
      // Même règle que le partage d'un post : seul un partage abouti compte.
      if (result.status == ShareResultStatus.success) stats.record(StatMetric.click, e.id);
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }
}
