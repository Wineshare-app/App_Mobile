import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

/// Feuille montante avec grabber + titre (p.35 « Adresse e-mail », p.41/49 « Filtrer »).
/// Cotes relevées au pixel sur la feuille « Filtrer » des événements : coins 38, retrait 30,
/// poignée à 7 du haut, titre à 20 sous la poignée.
Future<T?> showWsBottomSheet<T>(BuildContext context, {required String title, required Widget child}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WsColor.feedBackground,
      barrierColor: WsColor.evSheetScrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(r(WsDimens.filterSheetRadius)))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: formatWidth(WsDimens.sheetPadding), right: formatWidth(WsDimens.sheetPadding),
          top: formatHeight(7), bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + formatHeight(16),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: formatWidth(44), height: 4, decoration: BoxDecoration(color: WsColor.border, borderRadius: BorderRadius.circular(2)))),
          sh(20),
          Text(title, style: WsText.filterTitle),
          sh(16),
          child,
        ]),
      ),
    );
