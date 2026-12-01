import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/pro_event_card.dart';
import 'package:wineshare_pro/view/widget/pro_promo_card.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';

/// Onglet « Évènements & promos » du shell (p-083 / p-088).
///
/// Deux sous-onglets sur le motif exact de `establishment_tab_page.dart` : `WsSectionTabs` en
/// style `profile` + index local, même loader et même état d'erreur avec « Réessayer ».
///
/// Même parcours pour les deux sous-onglets : « Créer » ouvre le formulaire, « Modifier » le rouvre
/// prérempli après la modale (p-085 / p-107), « Supprimer » supprime après la modale (p-084 / p-106)
/// puis affiche l'écran de succès.
class EventsTabPage extends ConsumerStatefulWidget {
  const EventsTabPage({super.key});

  @override
  ConsumerState<EventsTabPage> createState() => _EventsTabPageState();
}

class _EventsTabPageState extends ConsumerState<EventsTabPage> {
  int _tab = 0;

  EdgeInsets get _hPad => EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

  @override
  Widget build(BuildContext context) {
    final fiche = ref.watch(myEstablishmentProvider);
    return SafeArea(
      child: Column(children: [
        sh(12),
        Padding(
          padding: _hPad,
          child: Align(alignment: Alignment.centerLeft, child: Text('app.events.title'.tr(), style: WsText.feedTitle)),
        ),
        sh(12),
        Padding(
          padding: _hPad,
          child: WsSectionTabs(
            labels: ['app.events.tabs.events'.tr(), 'app.events.tabs.promotions'.tr()],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
            style: WsSectionTabsStyle.profile,
          ),
        ),
        Expanded(
          child: fiche.when(
            loading: _loader,
            error: (_, _) => _error(),
            // `null` = le compte n'a pas encore de fiche. Sans elle, aucune des deux listes n'a
            // de clé de requête : on renvoie vers le 1er onglet du shell plutôt que d'afficher
            // une liste vide qui laisserait croire qu'il n'y a rien à publier. **C'est l'état de
            // 100 % des comptes** tant qu'aucun `ownerUid` n'est posé en base (T0).
            data: (e) => e == null
                ? WsEmptyState(
                    icon: Iconsax.shop_add,
                    title: 'app.events.no-establishment.title'.tr(),
                    message: 'app.events.no-establishment.message'.tr(),
                    actionLabel: 'app.events.no-establishment.action'.tr(),
                    onAction: () => AutoTabsRouter.of(context).setActiveIndex(0),
                  )
                : _section(),
          ),
        ),
      ]),
    );
  }

  /// Un seul sous-onglet est construit à la fois : `ref.watch` ne porte que sur la liste affichée.
  Widget _section() => _tab == 0
      ? _list<EventModel>(
          items: ref.watch(myEventsProvider),
          createLabel: 'app.events.create.event'.tr(),
          banner: ref.watch(isPremiumProvider) ? null : QuotaBanner.events(), // plus de limite pour un compte Premium
          emptyIcon: WsGlyphs.calendar,
          emptyKey: 'events',
          onCreate: () => context.router.push(EventFormRoute()),
          card: (e) => ProEventCard(event: e, onEdit: () => _editEvent(e), onDelete: () => _deleteEvent(e)),
        )
      : _list<ProPromotion>(
          items: ref.watch(myPromotionsProvider),
          createLabel: 'app.events.create.promotion'.tr(),
          banner: ref.watch(isPremiumProvider) ? null : QuotaBanner.promotions(),
          emptyIcon: Iconsax.ticket_discount,
          emptyKey: 'promotions',
          onCreate: () => context.router.push(PromotionFormRoute()),
          card: (p) => ProPromoCard(promo: p, onEdit: () => _editPromotion(p), onDelete: () => _deletePromotion(p)),
        );

  Future<void> _editEvent(EventModel e) async {
    if (await confirmEditEvent(context) && mounted) context.router.push(EventFormRoute(event: e));
  }

  Future<void> _deleteEvent(EventModel e) async {
    if (!await confirmDeleteEvent(context) || !mounted) return;
    final est = ref.read(myEstablishmentProvider).value;
    if (est == null) return;
    // Capturé avant l'`await` : `ref` est inutilisable si l'onglet est démonté pendant la suppression.
    final container = ProviderScope.containerOf(context, listen: false);
    EasyLoading.show();
    try {
      // Le serveur (onDeleteEvent) retire les réservations, recrédite les points et notifie les inscrits.
      await ref.read(eventProRepositoryProvider).delete(e.id, establishmentId: est.id);
    } catch (err, st) {
      debugPrint('suppression de ${e.id} impossible: $err\n$st');
      EasyLoading.showError('utils.error-default'.tr());
      return;
    }
    EasyLoading.dismiss();
    container.invalidate(myEventsProvider);
    if (mounted) context.router.push(successRoute('event-deleted'));
  }

  Future<void> _editPromotion(ProPromotion p) async {
    if (await confirmEditPromotion(context) && mounted) context.router.push(PromotionFormRoute(promotion: p));
  }

  Future<void> _deletePromotion(ProPromotion p) async {
    if (!await confirmDeletePromotion(context) || !mounted) return;
    final est = ref.read(myEstablishmentProvider).value;
    if (est == null) return;
    // Capturé avant l'`await` : `ref` est inutilisable si l'onglet est démonté pendant la suppression.
    final container = ProviderScope.containerOf(context, listen: false);
    EasyLoading.show();
    try {
      await ref.read(promotionProRepositoryProvider).delete(p.id, establishmentId: est.id);
    } catch (err, st) {
      debugPrint('suppression de ${p.id} impossible: $err\n$st');
      EasyLoading.showError('utils.error-default'.tr());
      return;
    }
    EasyLoading.dismiss();
    container.invalidate(myPromotionsProvider);
    if (mounted) context.router.push(successRoute('promotion-deleted'));
  }

  /// Même gabarit pour les deux sous-onglets : bouton de création, la liste (ou l'état vide),
  /// puis le bandeau de quota.
  ///
  /// Le bandeau n'apparaît qu'ici, donc **sur les documents réellement chargés** : ni pendant le
  /// chargement, ni sur l'erreur, ni sans fiche. Il reste visible à 0 document — annoncer la
  /// limite de 3 avant la première création, c'est tout son intérêt.
  Widget _list<T>({
    required AsyncValue<List<T>> items,
    required String createLabel,
    required VoidCallback onCreate,
    required Widget? banner,
    required IconData emptyIcon,
    required String emptyKey,
    required Widget Function(T) card,
  }) =>
      items.when(
        loading: _loader,
        error: (_, _) => _error(),
        data: (list) => list.isEmpty
            ? Column(children: [
                sh(WsDimens.eventCardGap),
                Padding(padding: _hPad, child: _createButton(createLabel, onCreate)),
                sh(WsDimens.eventCardGap),
                if (banner != null) Padding(padding: _hPad, child: banner),
                Expanded(
                  child: WsEmptyState(
                    icon: emptyIcon,
                    title: 'app.events.empty.$emptyKey.title'.tr(),
                    message: 'app.events.empty.$emptyKey.message'.tr(),
                  ),
                ),
              ])
            : ListView(
                // gouttières verticales de la liste : `eventCardGap` (13) est la seule gouttière MESURÉE entre
                // deux cartes d'évènement, reprise pour les marges du bloc et le bandeau.
                padding: _hPad.copyWith(top: formatHeight(WsDimens.eventCardGap), bottom: formatHeight(WsDimens.eventCardGap)),
                children: [
                  _createButton(createLabel, onCreate),
                  sh(WsDimens.eventCardGap),
                  for (final item in list) ...[card(item), sh(WsDimens.eventCardGap)],
                  if (banner != null) banner,
                ],
              ),
      );

  /// « + Créer un évènement » : pleine largeur, vert plein (p-083).
  /// `child` plutôt que `text` pour le « + » ; le style du libellé reste celui du thème.
  Widget _createButton(String label, VoidCallback onTap) => Button(
        themeName: UiThemeKeys.buttonPrimary,
        height: formatHeight(WsDimens.buttonHeight),
        onTap: onTap,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          // taille du « + » (`eventMemberIcon`, 20) et sa gouttière (`estTagGap`, 12) :
          // deux cotes mesurées ailleurs, aucune mesure possible sur p-083.
          Icon(WsGlyphs.add, size: formatWidth(WsDimens.eventMemberIcon), color: WsColor.white),
          sw(WsDimens.estTagGap),
          Text(label, style: WsText.button),
        ]),
      );

  Widget _loader() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: WsColor.primary),
          sh(12),
          Text('utils.loading'.tr(), style: WsText.bodySecondary),
        ]),
      );

  /// Un seul `invalidate` suffit : les deux listes dépendent de `myEstablishmentProvider` et se
  /// recalculent avec lui, que l'erreur vienne de la fiche ou de la requête sur la collection.
  Widget _error() => WsEmptyState(
        icon: Iconsax.warning_2,
        title: 'app.events.error.title'.tr(),
        message: 'app.events.error.message'.tr(),
        actionLabel: 'app.events.error.retry'.tr(),
        onAction: () => ref.invalidate(myEstablishmentProvider),
      );
}
