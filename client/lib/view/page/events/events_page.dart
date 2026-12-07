import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/view/widget/salon_widgets.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/event_dates.dart';
import 'package:wineshare/util/event_labels.dart';
import 'package:wineshare/view/page/events/event_filters_sheet.dart';

/// Onglet « Événements » (maquette PNG) : recherche, chips de catégorie, onglets
/// « Tous » / « Mes réservations », bande de dates et cartes d'événement.
class EventsPage extends HookConsumerWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useState(0);
    final filters = ref.watch(eventFiltersProvider);
    final search = useTextEditingController(text: filters.query);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

    return SafeArea(
      child: Column(children: [
        sh(12),
        WsPageHeader(title: 'app.tabs.events'.tr(), titleStyle: WsText.feedTitle, showBack: false),
        sh(WsDimens.evSectionGap),
        Padding(padding: hPad, child: _SearchBar(controller: search)),
        sh(WsDimens.evSectionGap),
        _CategoryChips(padding: hPad),
        sh(WsDimens.evSectionGap),
        Padding(
          padding: hPad,
          child: WsSectionTabs(
            labels: ['app.events.tabs.all'.tr(), 'app.events.tabs.mine'.tr()],
            index: tab.value,
            onChanged: (i) => tab.value = i,
            style: WsSectionTabsStyle.profile,
          ),
        ),
        sh(WsDimens.evSectionGap),
        Expanded(child: tab.value == 0 ? const _AllTab() : const _MyTab()),
      ]),
    );
  }
}

/// Champ de recherche + icône de filtres (posée sur le fond, sans pastille).
class _SearchBar extends ConsumerWidget {
  final TextEditingController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(eventFiltersProvider.select((f) => f.query));
    return Row(children: [
      Expanded(
        child: Container(
          height: formatHeight(WsDimens.searchField),
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.searchIconPadding)),
          decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.searchFieldRadius))),
          child: Row(children: [
            Icon(WsGlyphs.search, size: formatWidth(WsDimens.searchIcon), color: WsColor.navy50),
            sw(WsDimens.searchTextGap),
            Expanded(
              child: TextField(
                controller: controller,
                style: WsText.searchValue,
                textInputAction: TextInputAction.search,
                onChanged: (v) => ref.read(eventFiltersProvider.notifier).update((f) => f.copyWith(query: v)),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'app.events.search-hint'.tr(),
                  hintStyle: WsText.searchHint,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (query.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  controller.clear();
                  ref.read(eventFiltersProvider.notifier).update((f) => f.copyWith(query: ''));
                },
                child: Padding(
                  padding: EdgeInsets.only(left: formatWidth(8)),
                  child: Container(
                    width: formatWidth(WsDimens.searchClear),
                    height: formatWidth(WsDimens.searchClear),
                    decoration: const BoxDecoration(color: WsColor.navy50, shape: BoxShape.circle),
                    child: Icon(WsGlyphs.close, size: formatWidth(10), color: WsColor.white),
                  ),
                ),
              ),
          ]),
        ),
      ),
      sw(WsDimens.searchFilterGap),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showEventFiltersSheet(context, ref),
        child: Icon(WsGlyphs.setting4, size: formatWidth(WsDimens.searchFilterButton), color: WsColor.primaryFeed),
      ),
    ]);
  }
}

/// Rangée de chips de catégorie ; retaper le chip actif le désélectionne.
class _CategoryChips extends ConsumerWidget {
  final EdgeInsets padding;
  const _CategoryChips({required this.padding});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(eventFiltersProvider.select((f) => f.category));
    return SizedBox(
      height: formatHeight(WsDimens.chipHeight),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: EventLabels.filterCategories.length,
        separatorBuilder: (_, _) => sw(WsDimens.evChipGap),
        itemBuilder: (context, i) {
          final c = EventLabels.filterCategories[i];
          return WsChip(
            label: EventLabels.category(c),
            selected: selected == c,
            onTap: () => ref.read(eventFiltersProvider.notifier).update((f) => f.copyWith(category: selected == c ? null : c)),
          );
        },
      ),
    );
  }
}

/// Onglet « Tous » : bande de dates + cartes.
class _AllTab extends ConsumerWidget {
  const _AllTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(eventsProvider);
    final events = ref.watch(filteredEventsProvider);
    final salons = ref.watch(filteredSalonsProvider);
    // Salons en cours et à venir avant les évènements, salons terminés après.
    final now = DateTime.now();
    final items = <Object>[
      ...salons.where((s) => s.status(now) != SalonStatus.past),
      ...events,
      ...salons.where((s) => s.status(now) == SalonStatus.past),
    ];
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

    return Column(children: [
      Padding(padding: hPad, child: const _DateStrip()),
      sh(WsDimens.evSectionGap),
      Expanded(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => WsEmptyState(
            icon: Iconsax.warning_2,
            title: 'app.events.error-title'.tr(),
            message: 'app.events.error-message'.tr(),
            actionLabel: 'app.feed.retry'.tr(),
            onAction: () => ref.invalidate(eventsProvider),
          ),
          data: (_) => items.isEmpty
              ? WsEmptyState(icon: WsGlyphs.emojiSad, title: 'app.events.empty-title'.tr(), message: 'app.events.empty-message'.tr())
              : ListView.separated(
                  padding: hPad.copyWith(bottom: formatHeight(WsDimens.tabBarHeight)),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => sh(WsDimens.eventCardGap),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    if (item is SalonModel) return SalonCard(salon: item);
                    final e = item as EventModel;
                    return WsEventCard(
                      event: e,
                      labels: EventLabels.card(e),
                      onTap: () => context.router.root.push(EventRoute(id: e.id)),
                    );
                  },
                ),
        ),
      ),
    ]);
  }
}

/// Bande de 7 jours à partir d'aujourd'hui ; retaper le jour actif l'efface.
class _DateStrip extends ConsumerWidget {
  const _DateStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(eventFiltersProvider.select((f) => f.day));
    final today = DateTime.now();
    final days = [for (var i = 0; i < 7; i++) DateTime(today.year, today.month, today.day + i)];
    return Container(
      height: formatHeight(WsDimens.dateStrip),
      padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.dateStripPadding)),
      decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.dateStripRadius))),
      child: Row(children: [
        for (final d in days)
          Expanded(
            child: _DayTile(
              date: d,
              selected: selected != null && selected.year == d.year && selected.month == d.month && selected.day == d.day,
              onTap: () => ref.read(eventFiltersProvider.notifier).update((f) {
                final same = f.day != null && f.day!.year == d.year && f.day!.month == d.month && f.day!.day == d.day;
                return f.copyWith(day: same ? null : d);
              }),
            ),
          ),
      ]),
    );
  }
}

class _DayTile extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;
  const _DayTile({required this.date, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (day, weekday) = EventDates.strip(date);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: formatHeight(4)),
        decoration: selected
            ? BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.dateStripTileRadius)))
            : null,
        // FittedBox : chiffre + abréviation dépassent les 48 dp de la bande dès que le texte
        // est mis à l'échelle ; ils se réduisent au lieu de déborder.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(day, style: selected ? WsText.dateStripDaySelected : WsText.dateStripDay),
            sh(WsDimens.dateStripTileGap),
            Text(weekday, style: selected ? WsText.dateStripLabelSelected : WsText.dateStripLabel),
          ]),
        ),
      ),
    );
  }
}

/// Onglet « Mes réservations » : sections « À venir » et « Passés ».
class _MyTab extends ConsumerWidget {
  const _MyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myEventsProvider);
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    if (mine.upcoming.isEmpty && mine.past.isEmpty) {
      return WsEmptyState(icon: WsGlyphs.calendar, title: 'app.events.empty-mine-title'.tr(), message: 'app.events.empty-mine-message'.tr());
    }
    return ListView(
      padding: hPad.copyWith(bottom: formatHeight(WsDimens.tabBarHeight)),
      children: [
        if (mine.upcoming.isNotEmpty) ..._section(context, 'app.events.upcoming'.tr(), mine.upcoming),
        if (mine.past.isNotEmpty) ..._section(context, 'app.events.past'.tr(), mine.past, topGap: mine.upcoming.isNotEmpty),
      ],
    );
  }

  List<Widget> _section(BuildContext context, String title, List<EventModel> events, {bool topGap = false}) => [
        if (topGap) sh(WsDimens.estSectionGap),
        Text(title, style: WsText.eventSection),
        sh(WsDimens.estBlockGap),
        for (final (i, e) in events.indexed) ...[
          if (i > 0) sh(WsDimens.evRowGap),
          WsEventRow(
            event: e,
            dateLabel: e.startAt == null ? '' : EventDates.short(e.startAt!),
            categoryLabel: EventLabels.category(e.category),
            onTap: () => context.router.root.push(EventRoute(id: e.id)),
          ),
        ],
      ];
}
