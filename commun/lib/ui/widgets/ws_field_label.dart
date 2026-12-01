import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_text.dart';

/// Label de champ avec astérisque rouge (p.3 « Prénom* »). ui_kosmos ne sait pas colorer l'astérisque.
class WsFieldLabel extends StatelessWidget {
  final String text;
  final bool required;
  const WsFieldLabel({super.key, required this.text, this.required = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: formatHeight(6)),
        child: RichText(
          text: TextSpan(text: text, style: WsText.fieldLabel, children: [
            if (required) TextSpan(text: '*', style: WsText.fieldLabel.copyWith(color: WsColor.danger)),
          ]),
        ),
      );
}
