import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Feuille de sélection des tags, ouverte par la chip « + » de p-093.
/// Catalogue FIGÉ (`kEstablishmentTags`, 16 entrées) : le pro n'en invente aucun, sinon le
/// libellé affiché côté client diffèrerait d'une fiche à l'autre.
/// Rend `null` si la feuille est refermée sans valider.
Future<List<String>?> showEstTagsSheet(BuildContext context, {required List<String> selected}) =>
    showWsBottomSheet<List<String>>(
      context,
      title: 'app.establishment.tags'.tr(),
      child: EstTagsSheetBody(selected: selected, onDone: (v) => Navigator.of(context).pop(v)),
    );

/// Corps de la feuille, isolé du `showModalBottomSheet` pour être montable en test.
class EstTagsSheetBody extends StatefulWidget {
  final List<String> selected;
  final ValueChanged<List<String>> onDone;
  const EstTagsSheetBody({super.key, required this.selected, required this.onDone});

  @override
  State<EstTagsSheetBody> createState() => _EstTagsSheetBodyState();
}

class _EstTagsSheetBodyState extends State<EstTagsSheetBody> {
  late List<String> _sel = [...widget.selected];

  /// Un tap sur une chip déjà sélectionnée la retire ; au-delà du plafond, l'ajout est refusé
  /// et expliqué — un refus muet passerait pour un bug.
  void _toggle(String tag) {
    if (_sel.contains(tag)) {
      setState(() => _sel = _sel.where((t) => t != tag).toList());
      return;
    }
    if (_sel.length >= kMaxEstablishmentTags) {
      EasyLoading.showToast('app.establishment.tags-sheet.max'.tr(namedArgs: {'max': '$kMaxEstablishmentTags'}));
      return;
    }
    setState(() => _sel = [..._sel, tag]);
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('app.establishment.tags-sheet.hint'.tr(namedArgs: {'max': '$kMaxEstablishmentTags'}), style: WsText.bodySecondary),
        sh(WsDimens.estBlockGap),
        Wrap(
          spacing: formatWidth(WsDimens.estTagGap),
          runSpacing: formatHeight(WsDimens.estTagRunGap),
          children: [for (final t in kEstablishmentTags) WsChip(label: t, selected: _sel.contains(t), onTap: () => _toggle(t))],
        ),
        sh(WsDimens.estSectionGap),
        Button(
          text: 'utils.validate'.tr(),
          themeName: UiThemeKeys.buttonPrimary,
          // Au moins un tag est obligatoire (astérisque de p-093) : valider un ensemble vide
          // rendrait la fiche invisible sans que le pro comprenne pourquoi.
          enabled: _sel.isNotEmpty,
          onTap: () => widget.onDone(_sel),
          width: double.infinity,
        ),
      ]);
}
