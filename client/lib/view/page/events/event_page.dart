import 'package:cloud_functions/cloud_functions.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wineshare/consts/app_consts.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/util/event_dates.dart';
import 'package:wineshare/util/event_labels.dart';
import 'package:wineshare/util/require_login.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/util/wine_price.dart';
import 'package:wineshare/view/widget/event_map_card.dart';

/// Fiche d'un événement (maquette PNG 06 payant / 09 gratuit). Route racine, lecture invitée.
class EventPage extends ConsumerWidget {
  final String id;
  const EventPage({super.key, @PathParam('id') required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(eventsProvider).whenData((all) => all.where((e) => e.id == id).firstOrNull);
    return event.when(
      loading: () => const _Shell(child: Center(child: CircularProgressIndicator())),
      error: (_, _) => _Shell(
        child: WsEmptyState(
          icon: Iconsax.warning_2,
          title: 'app.events.error-title'.tr(),
          message: 'app.events.error-message'.tr(),
          actionLabel: 'app.feed.retry'.tr(),
          onAction: () => ref.invalidate(eventsProvider),
        ),
      ),
      data: (e) => e == null
          ? _Shell(child: WsEmptyState(icon: Iconsax.calendar_remove, title: 'app.events.unavailable-title'.tr(), message: 'app.events.unavailable-message'.tr()))
          : _Detail(event: e),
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

class _Detail extends HookConsumerWidget {
  final EventModel event;
  const _Detail({required this.event});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.read(statsRecorderProvider);
    // Le serveur rattache lui-même l'évènement à son établissement (spec §4.1).
    useEffect(() {
      stats.record(StatMetric.eventView, event.id);
      return null;
    }, [event.id]);
    final joined = (ref.watch(myReservationsProvider).value ?? const <String>{}).contains(event.id);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    return Scaffold(
      backgroundColor: WsColor.feedBackground,
      body: CustomScrollView(slivers: [
        WsHeroHeader(
          imageUrl: event.image,
          onBack: () => context.router.pop(),
          badge: event.partner ? WsPartnerBadge(label: 'app.events.partner-event'.tr()) : null,
          actions: [WsHeroButton.share(onTap: _share)],
          condensed: Text(event.title, style: WsText.estName, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        SliverPadding(
          padding: hPad.copyWith(top: formatHeight(WsDimens.estSectionGap), bottom: formatHeight(WsDimens.estSectionGap)),
          sliver: SliverList.list(children: [
            Text(event.title, style: WsText.eventPageTitle),
            sh(WsDimens.eventTagGap),
            Align(alignment: Alignment.centerLeft, child: WsChip(label: EventLabels.category(event.category))),
            sh(WsDimens.eventMetaTopGap),
            if (event.startAt != null) ...[
              _meta(WsGlyphs.calendar, EventDates.full(event.startAt!, event.endAt), WsText.eventDetailMeta, WsColor.primaryFeed),
              sh(WsDimens.eventMetaRowGap),
            ],
            if (event.venue.isNotEmpty) ...[
              _meta(WsGlyphs.location, event.venue, WsText.eventDetailMeta, WsColor.primaryFeed),
              sh(WsDimens.eventMetaRowGap),
            ],
            if (EventLabels.onSite(event) != null) ...[
              _meta(WsGlyphs.card, EventLabels.onSite(event)!, WsText.eventDetailMeta, WsColor.primaryFeed),
              sh(WsDimens.eventMetaRowGap),
            ],
            _meta(WsGlyphs.profile2user, EventLabels.seatsDetail(event), WsText.eventDetailSeats, WsColor.badgeRed),
            sh(WsDimens.estSectionGap),
            _map(ref, stats),
            sh(WsDimens.estSectionGap),
            if (event.description.isNotEmpty)
              WsExpandableText(event.description, style: WsText.eventDescription, linkStyle: WsText.eventReadMore, readMoreLabel: 'app.events.read-more'.tr(), maxLines: 3),
            if (event.partner) ...[
              sh(WsDimens.estSectionGap),
              _membersBanner(),
            ],
          ]),
        ),
      ]),
      bottomNavigationBar: _bottomBar(context, ref, joined),
    );
  }

  Widget _meta(IconData icon, String label, TextStyle style, Color iconColor) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: EdgeInsets.only(top: formatHeight(2)), child: Icon(icon, size: formatWidth(WsDimens.eventMetaIcon), color: iconColor)),
        sw(WsDimens.eventMetaIconGap),
        Expanded(child: Text(label, style: style)),
      ]);

  /// Carte figée sur l'adresse de l'établissement de l'évènement ; sans position connue
  /// (chargement, fiche absente ou sans coordonnées), bloc « S'y rendre ». Un appui ouvre l'itinéraire.
  Widget _map(WidgetRef ref, StatsRecorder stats) {
    final p = ref.watch(establishmentPositionProvider(event.establishmentId)).valueOrNull;
    return EventMapCard(position: p == null ? null : (p.$1, p.$2), premium: p?.$3 ?? false, onTap: () => _openMaps(stats));
  }

  Widget _membersBanner() => Container(
        height: formatHeight(WsDimens.eventMemberBanner),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.eventMemberPadding)),
        decoration: BoxDecoration(
          color: WsColor.eventMemberBg,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.eventMemberBorder),
        ),
        child: Row(children: [
          Icon(WsGlyphs.crown, size: formatWidth(WsDimens.eventMemberIcon), color: WsColor.badgeGold),
          sw(WsDimens.eventMemberIconGap),
          Expanded(child: Text('app.events.members-only'.tr(), style: WsText.eventMemberLabel, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      );

  /// « Participer » ou « Participer · 50 pts VIP » (les points en doré dans le même libellé).
  Widget _bottomBar(BuildContext context, WidgetRef ref, bool joined) {
    // Inscrit à un évènement pas encore commencé (le serveur refuse sinon) : le bouton désinscrit.
    final canLeave = joined && (event.startAt?.isAfter(DateTime.now()) ?? false);
    final disabled = (joined && !canLeave) || (!joined && event.isFull);
    // Lien d'inscription externe : en plus de l'inscription dans l'app, seulement s'il est valide et l'évènement pas passé.
    final bookingUri = event.isPast(DateTime.now()) ? null : event.registrationUri;
    return Container(
      decoration: const BoxDecoration(
        color: WsColor.white,
        boxShadow: [BoxShadow(color: WsColor.bottomBarShadow, blurRadius: 12, offset: Offset(0, -4))],
      ),
      padding: EdgeInsets.fromLTRB(
        formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBottomBarPaddingTop),
        formatWidth(WsDimens.hPadding), formatHeight(WsDimens.estBottomBarPaddingTop),
      ),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled ? null : () => canLeave ? _leave(context, ref) : _join(context, ref),
          child: Container(
            height: formatHeight(WsDimens.publishButtonHeight),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: disabled ? WsColor.textMuted : (canLeave ? WsColor.danger : WsColor.primaryFeed),
              borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
            ),
            child: Text.rich(TextSpan(children: [
              TextSpan(
                text: canLeave
                    ? 'app.events.leave'.tr()
                    : joined
                    ? 'app.events.joined'.tr()
                    : event.isFull
                        ? 'app.events.seats-full'.tr()
                        : 'app.events.join'.tr(),
                style: WsText.eventCta,
              ),
              if (!joined && !event.isFull && event.costsPoints)
                TextSpan(text: ' · ${EventLabels.points(event)}', style: WsText.eventCtaPoints),
            ])),
          ),
        ),
        if (bookingUri != null) ...[
          sh(WsDimens.eventMetaRowGap),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openRegistration(bookingUri),
            child: Container(
              height: formatHeight(WsDimens.publishButtonHeight),
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: WsColor.primaryFeed),
                borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
              ),
              child: Text('app.events.book-online'.tr(), style: WsText.semiBold(16, color: WsColor.primaryFeed)),
            ),
          ),
        ],
        ]),
      ),
    );
  }

  // ---- Actions

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    if (!await requireLogin(context) || !context.mounted) return;
    // Convention du projet (referral_page, my_account_page) pour lire les données WineShare.
    final balance = (ref.read(userProvider).userAppData as UserAppData?)?.vipPoints ?? 0;
    final cost = event.costsPoints ? event.vipCost : 0;
    final onSite = event.paidOnSite == true && event.onSitePrice != null ? formatEuros(event.onSitePrice!) : null;
    final confirmed = await showWsConfirmDialog(
      context,
      icon: cost > 0 ? WsGlyphs.crown : WsGlyphs.calendar,
      title: 'app.events.confirm.title'.tr(),
      message: cost > 0
          ? 'app.events.confirm.cost'.tr()
          : onSite != null
              ? 'app.events.confirm.on-site'.tr(namedArgs: {'price': onSite})
              : 'app.events.confirm.free'.tr(),
      confirmLabel: 'app.events.confirm.ok'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      extra: cost == 0 ? null : _costExtra(cost, balance),
    );
    if (!confirmed || !context.mounted) return;

    final uid = ref.read(userProvider).user?.id;
    if (uid == null) return;
    final failure = await ref.read(eventRepositoryProvider).join(eventId: event.id, uid: uid);
    if (failure == null) {
      ref.invalidate(eventsProvider);
      EasyLoading.showSuccess('app.events.joined-toast'.tr());
      return;
    }
    EasyLoading.showError(switch (failure) {
      JoinFailure.full => 'app.events.error.full'.tr(),
      JoinFailure.notEnoughPoints => 'app.events.error.points'.tr(),
      JoinFailure.alreadyJoined => 'app.events.error.already'.tr(),
      JoinFailure.missing => 'app.events.error.missing'.tr(),
    });
  }

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final confirmed = await showWsConfirmDialog(
      context,
      icon: Iconsax.calendar_remove,
      title: 'app.events.leave-confirm.title'.tr(),
      message: (event.costsPoints ? 'app.events.leave-confirm.cost' : 'app.events.leave-confirm.free').tr(),
      confirmLabel: 'app.events.leave-confirm.ok'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    EasyLoading.show(); // bloque les touchers : pas de second appui pendant l'appel (démarrage à froid)
    try {
      await ref.read(eventRepositoryProvider).leave(event.id);
      ref.invalidate(eventsProvider);
      await EasyLoading.dismiss();
      EasyLoading.showSuccess('app.events.left-toast'.tr());
    } on FirebaseFunctionsException catch (e) {
      await EasyLoading.dismiss();
      EasyLoading.showError((e.code == 'failed-precondition' ? 'app.events.error.leave-closed' : 'app.feed.action-failed').tr());
    } catch (_) {
      await EasyLoading.dismiss();
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }

  /// Montant en doré puis encart de solde : la maquette coupe la ligne juste avant « 50 points VIP »,
  /// donc l'accent tient dans le bloc `extra` sans toucher au widget partagé.
  Widget _costExtra(int cost, int balance) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text('app.events.confirm.cost-points'.tr(namedArgs: {'n': '$cost'}), style: WsText.confirmMessageVip, textAlign: TextAlign.center),
        sh(WsDimens.estSectionGap),
        Container(
          height: formatHeight(WsDimens.dialogExtraHeight),
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.dialogExtraPadding)),
          decoration: BoxDecoration(
            color: WsColor.postSurface,
            borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
            border: Border.all(color: WsColor.formCardBorder),
          ),
          child: Row(children: [
            Text('app.events.confirm.balance'.tr(), style: WsText.confirmBalanceLabel),
            const Spacer(),
            Text(
              'app.events.confirm.balance-value'.tr(namedArgs: {'from': '$balance', 'to': '${balance - cost}'}),
              style: WsText.confirmBalanceValue,
            ),
          ]),
        ),
      ]);

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(ShareParams(text: '${event.title} — $kShareBaseUrl/events/${event.id}'));
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }

  Future<void> _openRegistration(Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) EasyLoading.showError('app.feed.action-failed'.tr());
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }

  /// Ouvre les cartes sur l'ADRESSE de l'événement : il ne porte pas de coordonnées,
  /// donc une recherche par texte plutôt qu'un marqueur (MapLauncher exigerait un lat/lng).
  Future<void> _openMaps(StatsRecorder stats) async {
    final place = event.venue.isEmpty ? event.city : event.venue;
    if (place.isEmpty) return;
    try {
      if (await launchUrl(
        Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(place)}'),
        mode: LaunchMode.externalApplication,
      )) {
        stats.record(StatMetric.directions, event.establishmentId);
      }
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
    }
  }
}
