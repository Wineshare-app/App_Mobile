import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Contrôles des feuilles « Filtrer » (même dessin que la feuille des évènements).

class FilterLabel extends StatelessWidget {
  final String text;
  const FilterLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text, style: WsText.filterLabel);
}

/// Liste déroulante sur fond blanc (« Trier par »).
class FilterDropdown<T> extends StatelessWidget {
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  const FilterDropdown({super.key, required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(WsDimens.filterFieldHeight),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.eventMemberPadding)),
        decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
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
}

/// Curseur de distance de 1 à [max] km ; [max] = sans limite (`null`).
class FilterDistanceSlider extends StatelessWidget {
  final double? value;
  final double max;
  final ValueChanged<double?> onChanged;
  const FilterDistanceSlider({super.key, required this.value, required this.max, required this.onChanged});

  @override
  Widget build(BuildContext context) => SliderTheme(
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
          value: value ?? max,
          min: 1,
          max: max,
          // Pas de 1 km : le libellé arrondi (« 5 km ») est exactement le rayon appliqué.
          divisions: (max - 1).round(),
          onChanged: (v) => onChanged(v >= max ? null : v),
        ),
      );
}

/// Rangée libellé + interrupteur. La maquette montre le bleu système ; le vert de marque est
/// retenu (règle « WsColor uniquement »), comme la feuille des évènements.
class FilterSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const FilterSwitchRow({super.key, required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: formatHeight(WsDimens.filterSwitchRow),
        child: Row(children: [
          Expanded(child: Text(label, style: WsText.filterSwitch, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: WsColor.primaryFeed),
        ]),
      );
}

/// « Réinitialiser » (contour) et « Appliquer » (plein).
class FilterSheetButtons extends StatelessWidget {
  final String resetLabel, applyLabel;
  final VoidCallback onReset, onApply;
  const FilterSheetButtons({super.key, required this.resetLabel, required this.applyLabel, required this.onReset, required this.onApply});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Button(
            text: resetLabel,
            themeName: UiThemeKeys.buttonSecondary,
            height: formatHeight(WsDimens.filterButtonHeight),
            decoration: BoxDecoration(border: Border.all(color: WsColor.estSecondaryBorder), borderRadius: BorderRadius.circular(r(WsDimens.filterButtonRadius))),
            buttonTextStyle: WsText.filterButtonSecondary,
            onTap: onReset,
          ),
        ),
        sw(WsDimens.filterButtonGap),
        Expanded(
          child: Button(
            text: applyLabel,
            themeName: UiThemeKeys.buttonPrimary,
            height: formatHeight(WsDimens.filterButtonHeight),
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.filterButtonRadius))),
            buttonTextStyle: WsText.filterButton,
            onTap: onApply,
          ),
        ),
      ]);
}
