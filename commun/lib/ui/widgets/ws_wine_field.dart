import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../../models/wine_model.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// « Vin dégusté (optionnel) » (Figma 477:6132) : champ 50 px + liste de suggestions sous le champ.
class WsWineField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final List<WineModel> Function(String prefix) suggestionsOf;
  final ValueChanged<WineModel> onPicked;
  const WsWineField({super.key, required this.controller, required this.hint, required this.suggestionsOf, required this.onPicked});

  @override
  State<WsWineField> createState() => _WsWineFieldState();
}

class _WsWineFieldState extends State<WsWineField> {
  List<WineModel> _suggestions = const [];

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: formatHeight(WsDimens.formFieldHeight),
          padding: EdgeInsets.symmetric(horizontal: formatWidth(16)),
          decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
          child: Row(children: [
            Icon(WsGlyphs.glass, size: formatWidth(20), color: WsColor.navy),
            sw(10),
            Expanded(
              child: TextField(
                controller: widget.controller,
                style: WsText.formValue,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (v) => setState(() => _suggestions = widget.suggestionsOf(v)),
                decoration: InputDecoration(hintText: widget.hint, hintStyle: WsText.formHint, border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
              ),
            ),
          ]),
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: EdgeInsets.only(top: formatHeight(4)),
            decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), border: Border.all(color: WsColor.formCardBorder, width: .5)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final w in _suggestions)
                ListTile(
                  dense: true,
                  title: Text(w.name, style: WsText.formValue, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: w.appellation.isEmpty ? null : Text(w.appellation, style: WsText.formSubtitle),
                  onTap: () {
                    widget.controller.text = w.name;
                    setState(() => _suggestions = const []);
                    widget.onPicked(w);
                  },
                ),
            ]),
          ),
      ]);
}
