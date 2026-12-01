import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/util/event_labels.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/view/widget/filter_controls.dart';

/// Feuille « Filtrer » d'Explorer (p-041), sans « Types de vin proposés » (spec § 1.1, point 4).
/// Brouillon local appliqué d'un bloc : fermer sans « Appliquer » ne change rien.
Future<void> showExploreFiltersSheet(BuildContext context, WidgetRef ref) => showWsBottomSheet<void>(
      context,
      title: 'app.explore.filters.title'.tr(),
      child: _ExploreFiltersForm(ref: ref),
    );

/// Types proposés, dans l'ordre de la maquette.
const List<String> _kTypes = ['caviste', 'bar'];
const double _kMaxKm = 50;

class _ExploreFiltersForm extends StatefulWidget {
  final WidgetRef ref;
  const _ExploreFiltersForm({required this.ref});

  @override
  State<_ExploreFiltersForm> createState() => _ExploreFiltersFormState();
}

class _ExploreFiltersFormState extends State<_ExploreFiltersForm> {
  late ExploreFilters _draft = widget.ref.read(exploreFiltersProvider);

  void _set(ExploreFilters f) => setState(() => _draft = f);

  Widget _chips<T>(List<T> values, String Function(T) label, T? selected, void Function(T?) onPick) => Wrap(
        spacing: formatWidth(WsDimens.evChipGap),
        runSpacing: formatHeight(WsDimens.evChipGap),
        children: [
          for (final v in values) WsChip(label: label(v), selected: selected == v, onTap: () => onPick(selected == v ? null : v)),
        ],
      );

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        FilterLabel('app.explore.filters.sort'.tr()),
        sh(WsDimens.filterLabelGap),
        FilterDropdown<ExploreSort>(
          value: _draft.sort,
          items: {
            ExploreSort.relevance: 'app.explore.filters.sort-relevance'.tr(),
            ExploreSort.distance: 'app.explore.filters.sort-distance'.tr(),
            ExploreSort.rating: 'app.explore.filters.sort-rating'.tr(),
          },
          onChanged: (v) => _set(_draft.copyWith(sort: v)),
        ),
        sh(WsDimens.filterSectionGap),
        FilterLabel('app.explore.filters.types'.tr()),
        sh(WsDimens.filterLabelGap),
        _chips<String>(_kTypes, ExploreLabels.type, _draft.type, (v) => _set(_draft.copyWith(type: v))),
        sh(WsDimens.filterSectionGap),
        FilterLabel('app.explore.filters.category'.tr()),
        sh(WsDimens.filterLabelGap),
        _chips<EventCategory>(EventLabels.filterCategories, EventLabels.category, _draft.eventCategory, (v) => _set(_draft.copyWith(eventCategory: v))),
        sh(WsDimens.filterSectionGap),
        Row(children: [
          Expanded(child: FilterLabel('app.explore.filters.distance'.tr())),
          Text(
            _draft.maxDistanceKm == null
                ? 'app.explore.filters.distance-any'.tr()
                : 'app.explore.filters.distance-value'.tr(namedArgs: {'n': '${_draft.maxDistanceKm!.round()}'}),
            style: WsText.filterDistance,
          ),
        ]),
        sh(WsDimens.filterLabelGap),
        FilterDistanceSlider(value: _draft.maxDistanceKm, max: _kMaxKm, onChanged: (v) => _set(_draft.copyWith(maxDistanceKm: v))),
        FilterSwitchRow(label: 'app.explore.filters.partners'.tr(), value: _draft.partnersOnly, onChanged: (v) => _set(_draft.copyWith(partnersOnly: v))),
        FilterSwitchRow(label: 'app.explore.filters.open-now'.tr(), value: _draft.openNow, onChanged: (v) => _set(_draft.copyWith(openNow: v))),
        sh(WsDimens.estSectionGap),
        FilterSheetButtons(
          resetLabel: 'app.explore.filters.reset'.tr(),
          applyLabel: 'app.explore.filters.apply'.tr(),
          onReset: () => _set(_draft.cleared()),
          onApply: () {
            widget.ref.read(exploreFiltersProvider.notifier).state = _draft;
            Navigator.of(context).pop();
          },
        ),
      ]);
}
