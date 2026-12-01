import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/util/opening_hours.dart';
import 'package:wineshare_pro/view/widget/day_hours_sheet.dart';
import 'package:wineshare_pro/view/widget/establishment_form.dart';

/// Les deux sous-onglets de la fiche, « Informations générales » puis « Horaires d'ouverture » (p-093 / p-094) :
/// la barre d'onglets et le contenu défilant, sans en-tête ni pied. Partagés par l'onglet Établissement du shell et
/// par l'inscription du pro (p-104 / p-105), qui y mettent chacun leur propre chrome. L'état vit dans
/// `establishmentFormControllerProvider`, pas ici.
class EstablishmentSections extends StatelessWidget {
  final EstablishmentModel? e;
  final int tab;
  final ValueChanged<int> onTab;
  const EstablishmentSections({super.key, required this.e, required this.tab, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));
    return Column(children: [
      Padding(
        padding: hPad,
        child: WsSectionTabs(
          labels: ['app.establishment.tabs.info'.tr(), 'app.establishment.tabs.hours'.tr()],
          index: tab,
          onChanged: onTab,
          style: WsSectionTabsStyle.profile,
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: hPad.copyWith(top: formatHeight(WsDimens.estSectionGap), bottom: formatHeight(WsDimens.estSectionGap)),
          child: tab == 0 ? EstablishmentForm(establishment: e) : _Hours(e: e),
        ),
      ),
    ]);
  }
}

/// Onglet « Horaires d'ouverture » (p-094), éditable.
///
/// Il lit et écrit le MÊME état que l'onglet « Informations générales » : c'est ce qui fait que
/// la barre « Enregistrer » et la modale p-095 se déclenchent aussi depuis ici.
class _Hours extends ConsumerStatefulWidget {
  final EstablishmentModel? e;
  const _Hours({required this.e});

  @override
  ConsumerState<_Hours> createState() => _HoursState();
}

class _HoursState extends ConsumerState<_Hours> {
  /// Même motif que `EstablishmentForm` : valeurs de départ calculées sans toucher au provider
  /// (Riverpod interdit de le modifier pendant un cycle de vie de widget), `hydrate` les repose
  /// ensuite et il est idempotent.
  late final EstablishmentFormState _seed;

  EstablishmentFormController get _c => ref.read(establishmentFormControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final current = ref.read(establishmentFormControllerProvider);
    _seed = current.hydrated ? current : EstablishmentFormState.from(widget.e);
    Future.microtask(() => _c.hydrate(widget.e));
  }

  Future<void> _editDay(String key, dynamic day) async {
    final picked = await showEstDayHoursSheet(context, dayKey: key, day: day);
    if (picked != null) _c.setDay(key, picked);
  }

  @override
  Widget build(BuildContext context) {
    final watched = ref.watch(establishmentFormControllerProvider);
    final s = watched.hydrated ? watched : _seed;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _visibleCard(s),
      sh(WsDimens.estSectionGap),
      WsFieldLabel(text: 'app.establishment.hours.title'.tr()),
      // Les 7 jours sont toujours rendus : une fiche sans horaires s'ouvre sur 7 « Fermé » à
      // remplir, un état vide non éditable serait un cul-de-sac.
      for (var i = 0; i < kOpeningHoursDays.length; i++) _dayRow(s.openingHours, kOpeningHoursDays[i], first: i == 0),
    ]);
  }

  /// Carte « Établissement visible » de p-094. Le toggle agit sur le brouillon ; rien ne part
  /// en base avant « Enregistrer », et une fiche incomplète y repasse à `false` (cf. `diff`).
  Widget _visibleCard(EstablishmentFormState s) => Container(
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.estChipPadding), vertical: formatHeight(WsDimens.estTagGap)),
        decoration: BoxDecoration(
          color: WsColor.formCardBg,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.border),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('app.establishment.visible.title'.tr(), style: WsText.proToggleTitle),
              Text('app.establishment.visible.subtitle'.tr(), style: WsText.proToggleSubtitle),
            ]),
          ),
          KosmosSwicth(isActive: s.visible, themeName: WsThemeKeys.switcherPro, onSwipe: _c.setVisible),
        ]),
      );

  Widget _dayRow(Map<String, dynamic> hours, String key, {required bool first}) {
    final day = hours[key];
    final open = OpeningHours.rangeOf(day) != null;
    return Column(children: [
      if (!first) Container(height: 1, color: WsColor.proHourDivider),
      InkWell(
        onTap: () => _editDay(key, day),
        child: SizedBox(
          height: formatHeight(WsDimens.proHourRow),
          child: Row(children: [
            Text('app.establishment.days.$key'.tr(), style: open ? WsText.proDayName : WsText.proDayNameClosed),
            const Spacer(),
            Text(
              OpeningHours.formatRange(day, closedLabel: 'app.establishment.hours.closed'.tr()),
              style: open ? WsText.proDayHours : WsText.proDayClosed,
            ),
          ]),
        ),
      ),
    ]);
  }
}
