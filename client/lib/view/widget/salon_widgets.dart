import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wineshare/provider/salon_provider.dart';
import 'package:wineshare/util/event_dates.dart';

/// « Prochainement », « En cours » ou « Terminé ».
String salonStatusLabel(SalonModel s) => 'app.salons.status.${s.status(DateTime.now()).name}'.tr();

/// « 14 juin – 16 juin » (une seule date pour un salon d'un jour).
String salonDates(SalonModel s) {
  String day(DateTime d) => '${d.day} ${'date.month-index.${d.month}'.tr()}';
  final start = day(s.startAt), end = day(s.endAt);
  return start == end ? '$start · ${EventDates.time(s.startAt)} – ${EventDates.time(s.endAt)}' : '$start – $end';
}

class SalonStatusTag extends StatelessWidget {
  final SalonModel salon;
  const SalonStatusTag({super.key, required this.salon});

  @override
  Widget build(BuildContext context) {
    final color = switch (salon.status(DateTime.now())) {
      SalonStatus.ongoing => WsColor.primaryFeed,
      SalonStatus.upcoming => WsColor.navy,
      SalonStatus.past => WsColor.textMuted,
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: formatWidth(10), vertical: formatHeight(4)),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
      child: Text(salonStatusLabel(salon), style: WsText.bold(11, color: WsColor.white)),
    );
  }
}

class _SalonImage extends StatelessWidget {
  final String? url;
  const _SalonImage(this.url);

  @override
  Widget build(BuildContext context) => SizedBox(
        height: formatHeight(WsDimens.eventCardImage),
        width: double.infinity,
        child: url == null
            ? const ColoredBox(color: WsColor.surfaceMuted, child: Icon(WsGlyphs.calendar, color: WsColor.textMuted))
            : CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
      );
}

/// Carte d'un salon dans l'onglet « Événements ».
class SalonCard extends StatelessWidget {
  final SalonModel salon;
  const SalonCard({super.key, required this.salon});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showSalonSheet(context, salon),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: WsColor.postSurface, borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), border: Border.all(color: WsColor.evCardBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              _SalonImage(salon.image),
              Positioned(top: formatHeight(WsDimens.eventBadgeInset), left: formatWidth(WsDimens.eventBadgeInset), child: SalonStatusTag(salon: salon)),
            ]),
            Padding(
              padding: EdgeInsets.all(formatWidth(WsDimens.eventCardPadding)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(salon.name, style: WsText.eventTitle, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  sw(WsDimens.estBlockGap),
                  WsEventTag(label: 'app.salons.tag'.tr()),
                ]),
                sh(WsDimens.eventCardRowGap),
                Text([salonDates(salon), salon.city].where((e) => e.isNotEmpty).join(' · '), style: WsText.eventMeta),
              ]),
            ),
          ]),
        ),
      );
}

/// Fiche d'un salon : la photo et les informations.
Future<void> showSalonSheet(BuildContext context, SalonModel salon) {
  final price = salon.price;
  final ticket = parseRegistrationUri(salon.ticketUrl);
  Widget line(IconData icon, String text) => Padding(
        padding: EdgeInsets.only(bottom: formatHeight(8)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.postDescription),
          sw(8),
          Expanded(child: Text(text, style: WsText.estMeta)),
        ]),
      );
  return showWsBottomSheet<void>(
    context,
    title: salon.name,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .65),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), child: _SalonImage(salon.image)),
          sh(12),
          SalonStatusTag(salon: salon),
          sh(12),
          line(WsGlyphs.calendar, salonDates(salon)),
          if (salon.hours.isNotEmpty) line(WsGlyphs.clock, salon.hours),
          if (salon.address.isNotEmpty || salon.city.isNotEmpty) line(WsGlyphs.location, [salon.address, salon.city].where((e) => e.isNotEmpty).join(', ')),
          if (price != null) Text(price == 0 ? 'app.salons.free'.tr() : 'app.salons.price'.tr(namedArgs: {'price': price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2).replaceAll('.', ',')}), style: WsText.estMeta),
          if (salon.description.isNotEmpty) ...[sh(12), Text(salon.description, style: WsText.estDescription)],
          if (salon.exhibitors.isNotEmpty) ...[
            sh(12),
            Text('app.salons.exhibitors'.tr(), style: WsText.eventSection),
            sh(6),
            for (final e in salon.exhibitors) Text('• $e', style: WsText.estMeta),
          ],
          if (ticket != null && salon.status(DateTime.now()) != SalonStatus.past) ...[
            sh(16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: WsColor.primaryFeed),
                onPressed: () async {
                  if (!await launchUrl(ticket, mode: LaunchMode.externalApplication)) EasyLoading.showError('app.feed.action-failed'.tr());
                },
                child: Text('app.salons.tickets'.tr()),
              ),
            ),
          ],
        ]),
      ),
    ),
  );
}

/// Ouvre la fiche du salon identifié par une publication ; sans effet s'il n'est plus publié.
Future<void> openSalon(BuildContext context, WidgetRef ref, String id) async {
  try {
    final salons = await ref.read(salonRepositoryProvider).watchVisible().first;
    final salon = salons.where((s) => s.id == id).firstOrNull;
    if (!context.mounted) return;
    if (salon == null) {
      EasyLoading.showToast('app.salons.unavailable'.tr());
      return;
    }
    await showSalonSheet(context, salon);
  } catch (_) {
    EasyLoading.showError('app.feed.action-failed'.tr());
  }
}

/// Choix d'un salon à la publication.
Future<SalonModel?> showSalonPicker(BuildContext context, List<SalonModel> salons) => showWsBottomSheet<SalonModel>(
      context,
      title: 'app.salons.pick-title'.tr(),
      child: Builder(
        builder: (sheet) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .5),
          child: ListView(shrinkWrap: true, children: [
            for (final s in salons)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.name, style: WsText.formValue),
                subtitle: Text([salonDates(s), s.city].where((e) => e.isNotEmpty).join(' · '), style: WsText.estMeta),
                trailing: SalonStatusTag(salon: s),
                onTap: () => Navigator.of(sheet).pop(s),
              ),
          ]),
        ),
      ),
    );
