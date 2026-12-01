import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';
import 'ws_rating_row.dart';

/// U5.5 « Dégustation publiée ! » (Figma 477:6161) : coche 84, titre, message, carte de notation, deux boutons.
class WsPublishSuccess extends StatelessWidget {
  final String title, message, ratePrefix, placeName, submitLabel, laterLabel;
  final double rating;
  final ValueChanged<double> onRating;
  final VoidCallback onSubmit, onLater;
  final bool submitting;
  const WsPublishSuccess({super.key, required this.title, required this.message, required this.ratePrefix, required this.placeName, required this.rating, required this.onRating, required this.submitLabel, required this.laterLabel, required this.onSubmit, required this.onLater, this.submitting = false});

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(WsGlyphs.tickCircle, size: formatWidth(WsDimens.successIcon), color: WsColor.primaryFeed),
              sh(16),
              Text(title, style: WsText.successTitle, textAlign: TextAlign.center),
              sh(16),
              SizedBox(width: formatWidth(250), child: Text(message, style: WsText.successMessage, textAlign: TextAlign.center)),
              sh(24),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(formatWidth(13)),
                decoration: BoxDecoration(color: WsColor.formCardBg, borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), border: Border.all(color: WsColor.formCardBorder)),
                child: Column(children: [
                  Text.rich(TextSpan(text: ratePrefix, style: WsText.successMessage, children: [TextSpan(text: placeName, style: WsText.successPlace)]), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                  sh(8),
                  WsRatingRow(value: rating, onChanged: onRating),
                ]),
              ),
            ]),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(8), formatWidth(WsDimens.hPadding), formatHeight(24)),
          child: Column(children: [
            Button(
              text: submitLabel, themeName: UiThemeKeys.buttonPrimary, isLoading: submitting, enabled: rating > 0 && !submitting,
              onTap: onSubmit, height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
              decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
              buttonTextStyle: WsText.publishButton,
            ),
            sh(10),
            Button(
              text: laterLabel, themeName: UiThemeKeys.buttonSecondary, onTap: onLater, height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
              decoration: BoxDecoration(border: Border.all(color: WsColor.secondaryButtonBorder), borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
              buttonTextStyle: WsText.publishButtonSecondary,
            ),
          ]),
        ),
      ]);
}
