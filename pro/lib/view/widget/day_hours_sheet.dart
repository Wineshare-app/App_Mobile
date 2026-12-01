import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/util/opening_hours.dart';

/// Feuille d'édition d'UN jour d'horaires, ouverte par un tap sur sa ligne (p-094).
/// Aucun sélecteur n'est dessiné sur la maquette : on suit le motif de feuille déjà employé
/// partout dans l'app (`showWsBottomSheet`, comme la feuille de tags).
/// Rend `null` si la feuille est refermée sans valider.
Future<Map<String, dynamic>?> showEstDayHoursSheet(BuildContext context, {required String dayKey, required dynamic day}) =>
    showWsBottomSheet<Map<String, dynamic>>(
      context,
      title: 'app.establishment.days.$dayKey'.tr(),
      child: EstDayHoursSheetBody(day: day, onDone: (v) => Navigator.of(context).pop(v)),
    );

/// Corps de la feuille, isolé du `showModalBottomSheet` pour être montable en test.
class EstDayHoursSheetBody extends StatefulWidget {
  /// Le jour tel qu'il est en base : `Map`, absent, ou valeur inattendue — lu par `rangeOf`.
  final dynamic day;
  final ValueChanged<Map<String, dynamic>> onDone;
  const EstDayHoursSheetBody({super.key, required this.day, required this.onDone});

  @override
  State<EstDayHoursSheetBody> createState() => _EstDayHoursSheetBodyState();
}

class _EstDayHoursSheetBodyState extends State<EstDayHoursSheetBody> {
  late final _range = OpeningHours.rangeOf(widget.day);
  late bool _closed = _range == null;
  late TimeOfDay? _open = _range == null ? null : _time(_range.open);
  late TimeOfDay? _close = _range == null ? null : _time(_range.close);

  static TimeOfDay _time(int minutes) {
    final m = minutes % 1440;
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  /// `open == close` n'est PAS « ouvert 24 h/24 » : ce n'est ni dessiné ni demandé.
  bool get _sameHour => !_closed && _open != null && _close != null && _minutes(_open!) == _minutes(_close!);

  /// Fermeture antérieure à l'ouverture au-delà de 06:00 (10:00 – 08:00) : refusée, le lendemain n'est admis que pour la nuit.
  bool get _badClose =>
      !_closed && _open != null && _close != null && !_sameHour && !OpeningHours.closeAllowed(open: _minutes(_open!), close: _minutes(_close!));

  bool get _canValidate => _closed || (_open != null && _close != null && !_sameHour && !_badClose);

  void _done() => widget.onDone(_closed
      ? {'closed': true}
      // `close` part brut : la normalisation (minuit = 1440, débordement sur le lendemain)
      // est faite une seule fois, au moment d'écrire.
      : {'closed': false, 'open': _minutes(_open!), 'close': _minutes(_close!)});

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('app.establishment.hours.closed'.tr(), style: WsText.proToggleTitle)),
          // Même thème que le toggle « Établissement visible » : l'app pro n'en a pas d'autre.
          KosmosSwicth(isActive: _closed, themeName: WsThemeKeys.switcherPro, onSwipe: (v) => setState(() => _closed = v)),
        ]),
        if (!_closed) ...[
          sh(WsDimens.estSectionGap),
          _hour('app.establishment.hours-sheet.open'.tr(), _open, (v) => setState(() => _open = v)),
          sh(WsDimens.estSectionGap),
          _hour('app.establishment.hours-sheet.close'.tr(), _close, (v) => setState(() => _close = v)),
        ],
        if (_sameHour) ...[
          sh(WsDimens.estTagGap),
          Text('app.establishment.hours-sheet.same'.tr(), style: WsText.proDayClosed),
        ],
        if (_badClose) ...[
          sh(WsDimens.estTagGap),
          Text('app.establishment.hours-sheet.before'.tr(), style: WsText.proDayClosed),
        ],
        sh(WsDimens.estSectionGap),
        Button(
          text: 'utils.validate'.tr(),
          themeName: UiThemeKeys.buttonPrimary,
          enabled: _canValidate,
          onTap: _done,
          width: double.infinity,
        ),
      ]);

  /// `FormHourField` du package : champ thémé par `UiThemeKeys.formField` (fond blanc, coins
  /// arrondis, indication grise) et sélecteur d'heure natif au tap.
  Widget _hour(String label, TimeOfDay? value, ValueChanged<TimeOfDay> onChanged) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        WsFieldLabel(text: label),
        // `currentHour` ET `initialValue` : le champ n'affiche sa valeur que si les deux sont
        // posées, et n'en redessine une nouvelle que depuis `currentHour`.
        FormHourField(currentHour: value, initialValue: value, onChanged: onChanged, themeName: UiThemeKeys.formField),
      ]);
}
