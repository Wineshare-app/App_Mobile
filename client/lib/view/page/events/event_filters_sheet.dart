import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/util/event_labels.dart';

/// Feuille « Filtrer » de l'onglet Événements (maquette PNG 05).
/// Les critères sont édités en local puis appliqués d'un bloc : fermer la feuille sans
/// « Appliquer » ne doit rien changer à la liste derrière.
Future<void> showEventFiltersSheet(BuildContext context, WidgetRef ref) => showWsBottomSheet<void>(
      context,
      title: 'app.events.filters.title'.tr(),
      child: _FiltersForm(ref: ref),
    );

class _FiltersForm extends StatefulWidget {
  final WidgetRef ref;
  const _FiltersForm({required this.ref});

  @override
  State<_FiltersForm> createState() => _FiltersFormState();
}

class _FiltersFormState extends State<_FiltersForm> {
  late EventFilters _draft = widget.ref.read(eventFiltersProvider);

  static const double _maxKm = 50;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('app.events.filters.sort'.tr()),
        sh(WsDimens.filterLabelGap),
        _dropdown<EventSort>(
          value: _draft.sort,
          items: {
            EventSort.relevance: 'app.events.filters.sort-relevance'.tr(),
            EventSort.dateAsc: 'app.events.filters.sort-date'.tr(),
            EventSort.distance: 'app.events.filters.sort-distance'.tr(),
          },
          onChanged: (v) => setState(() => _draft = _draft.copyWith(sort: v)),
        ),
        sh(WsDimens.filterSectionGap),
        _label('app.events.filters.category'.tr()),
        sh(WsDimens.filterLabelGap),
        Wrap(
          spacing: formatWidth(WsDimens.evChipGap),
          runSpacing: formatHeight(WsDimens.evChipGap),
          children: [
            for (final c in EventLabels.filterCategories)
              WsChip(
                label: EventLabels.category(c),
                selected: _draft.category == c,
                onTap: () => setState(() => _draft = _draft.copyWith(category: _draft.category == c ? null : c)),
              ),
          ],
        ),
        sh(WsDimens.filterSectionGap),
        _label('app.events.filters.date'.tr()),
        sh(WsDimens.filterLabelGap),
        _dateField(),
        sh(WsDimens.filterSectionGap),
        Row(children: [
          Expanded(child: _label('app.events.filters.distance'.tr())),
          Text(
            _draft.maxDistanceKm == null
                ? 'app.events.filters.date-any'.tr()
                : 'app.events.filters.distance-value'.tr(namedArgs: {'n': '${_draft.maxDistanceKm!.round()}'}),
            style: WsText.filterDistance,
          ),
        ]),
        sh(WsDimens.filterLabelGap),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: formatHeight(WsDimens.filterSliderTrack),
            activeTrackColor: WsColor.primaryFeed,
            inactiveTrackColor: WsColor.evSliderTrack,
            thumbColor: WsColor.primaryFeed,
            overlayShape: SliderComponentShape.noOverlay,
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: formatWidth(WsDimens.filterSliderThumb) / 2),
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: _draft.maxDistanceKm ?? _maxKm,
            min: 1,
            max: _maxKm,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(maxDistanceKm: v >= _maxKm ? null : v)),
          ),
        ),
        _switch('app.events.filters.partners'.tr(), _draft.partnersOnly, (v) => setState(() => _draft = _draft.copyWith(partnersOnly: v))),
        _switch('app.events.filters.seats'.tr(), _draft.withSeatsOnly, (v) => setState(() => _draft = _draft.copyWith(withSeatsOnly: v))),
        _switch('app.events.filters.free'.tr(), _draft.freeOnly, (v) => setState(() => _draft = _draft.copyWith(freeOnly: v))),
        sh(WsDimens.estSectionGap),
        Row(children: [
          Expanded(
            child: Button(
              text: 'app.events.filters.reset'.tr(),
              themeName: UiThemeKeys.buttonSecondary,
              height: formatHeight(WsDimens.filterButtonHeight),
              decoration: BoxDecoration(border: Border.all(color: WsColor.estSecondaryBorder), borderRadius: BorderRadius.circular(r(WsDimens.filterButtonRadius))),
              buttonTextStyle: WsText.filterButtonSecondary,
              onTap: () => setState(() => _draft = _draft.cleared()),
            ),
          ),
          sw(WsDimens.filterButtonGap),
          Expanded(
            child: Button(
              text: 'app.events.filters.apply'.tr(),
              themeName: UiThemeKeys.buttonPrimary,
              height: formatHeight(WsDimens.filterButtonHeight),
              decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.filterButtonRadius))),
              buttonTextStyle: WsText.filterButton,
              onTap: () {
                widget.ref.read(eventFiltersProvider.notifier).state = _draft;
                Navigator.of(context).pop();
              },
            ),
          ),
        ]),
      ]);

  Widget _label(String text) => Text(text, style: WsText.filterLabel);

  Widget _field({required Widget child}) => Container(
        height: formatHeight(WsDimens.filterFieldHeight),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.eventMemberPadding)),
        decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        child: child,
      );

  Widget _dropdown<T>({required T value, required Map<T, String> items, required ValueChanged<T> onChanged}) => _field(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            icon: Icon(WsGlyphs.chevronDown, size: formatWidth(18), color: WsColor.navy),
            style: WsText.filterValue,
            dropdownColor: WsColor.surface,
            items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value, style: WsText.filterValue))],
            onChanged: (v) => v == null ? null : onChanged(v),
          ),
        ),
      );

  /// « Mon choix » ouvre le sélecteur de date natif ; le jour choisi rejoint la bande de dates.
  Widget _dateField() => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          final now = DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: _draft.day ?? now,
            firstDate: DateTime(now.year - 1),
            lastDate: DateTime(now.year + 2),
          );
          if (picked != null) setState(() => _draft = _draft.copyWith(day: picked));
        },
        child: _field(
          child: Row(children: [
            Expanded(
              child: Text(
                _draft.day == null ? 'app.events.filters.date-any'.tr() : '${_draft.day!.day}/${_draft.day!.month}/${_draft.day!.year}',
                style: WsText.filterValue,
              ),
            ),
            Icon(WsGlyphs.chevronDown, size: formatWidth(18), color: WsColor.navy),
          ]),
        ),
      );

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) => SizedBox(
        height: formatHeight(WsDimens.filterSwitchRow),
        child: Row(children: [
          Expanded(child: Text(label, style: WsText.filterSwitch, maxLines: 1, overflow: TextOverflow.ellipsis)),
          // La maquette montre le bleu système ; le vert de marque est retenu ici (règle « WsColor uniquement »).
          Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: WsColor.primaryFeed),
        ]),
      );
}
