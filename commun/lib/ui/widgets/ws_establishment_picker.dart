import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../models/establishment_model.dart';
import '../../utils/geo.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import '../theme/ws_theme.dart';

/// Sélection manuelle d'un établissement (écran absent de la section Figma : gabarit bottom sheet + recherche, écart spec §7).
Future<EstablishmentModel?> showWsEstablishmentPicker(BuildContext context, {required List<EstablishmentModel> items, required String title, required String searchHint, required String emptyLabel}) =>
    showModalBottomSheet<EstablishmentModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WsColor.feedBackground,
      barrierColor: WsColor.overlay,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.radiusSheet)))),
      builder: (ctx) => _Picker(items: items, title: title, searchHint: searchHint, emptyLabel: emptyLabel),
    );

class _Picker extends StatefulWidget {
  final List<EstablishmentModel> items;
  final String title, searchHint, emptyLabel;
  const _Picker({required this.items, required this.title, required this.searchHint, required this.emptyLabel});
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = normalize(_query.trim());
    final hits = widget.items.where((e) => q.isEmpty || normalize(e.name).contains(q) || normalize(e.city).contains(q)).toList();
    return DraggableScrollableSheet(
      expand: false, initialChildSize: .85, minChildSize: .5, maxChildSize: .95,
      builder: (ctx, scroll) => Column(children: [
        sh(8),
        Center(child: Container(width: formatWidth(80), height: 4, decoration: BoxDecoration(color: WsColor.border, borderRadius: BorderRadius.circular(2)))),
        Padding(padding: EdgeInsets.fromLTRB(formatWidth(28), formatHeight(24), formatWidth(28), formatHeight(12)), child: Align(alignment: Alignment.centerLeft, child: Text(widget.title, style: WsText.sheetTitle))),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
          child: TextField(
            autofocus: true,
            style: WsText.formValue,
            onChanged: (v) => setState(() => _query = v),
            decoration: wsInputDecoration.copyWith(hintText: widget.searchHint, hintStyle: WsText.formHint, prefixIcon: const Icon(WsGlyphs.search, color: WsColor.navy50)),
          ),
        ),
        sh(8),
        Expanded(
          child: hits.isEmpty
              ? Center(child: Text(widget.emptyLabel, style: WsText.bodySecondary))
              : ListView.builder(
                  controller: scroll,
                  itemCount: hits.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: const Icon(Iconsax.shop, color: WsColor.primaryFeed),
                    title: Text(hits[i].name, style: WsText.formCardTitle),
                    subtitle: hits[i].city.isEmpty ? null : Text(hits[i].city, style: WsText.formSubtitle),
                    onTap: () => Navigator.of(ctx).pop(hits[i]),
                  ),
                ),
        ),
      ]),
    );
  }
}
