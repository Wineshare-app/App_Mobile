import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

class WsSheetAction<T> {
  final String label;
  final T value;
  final bool destructive;
  const WsSheetAction({required this.label, required this.value, this.destructive = false});
}

/// « Que souhaitez-vous faire ? » (Figma 477:5118, p.14/p.17) : boîte 300 px centrée, actions 48 px, destructive en rouge.
Future<T?> showWsActionSheet<T>(BuildContext context, {required String title, required List<WsSheetAction<T>> actions}) => showDialog<T>(
      context: context,
      barrierColor: WsColor.overlay,
      builder: (ctx) => Dialog(
        backgroundColor: WsColor.actionSheetBg,
        insetPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(WsDimens.actionSheetRadius))),
        child: SizedBox(
          width: formatWidth(WsDimens.actionSheetWidth),
          child: Padding(
            padding: EdgeInsets.all(formatWidth(14)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(padding: EdgeInsets.all(formatWidth(8)), child: Text(title, style: WsText.actionSheetTitle, textAlign: TextAlign.center)),
              sh(10),
              for (final (i, a) in actions.indexed) ...[
                if (i > 0) sh(10),
                SizedBox(
                  width: double.infinity,
                  height: formatHeight(WsDimens.actionHeight),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: WsColor.actionButtonBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(a.value),
                    child: Text(a.label, style: a.destructive ? WsText.actionLabel.copyWith(color: WsColor.actionDestructive) : WsText.actionLabel),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
