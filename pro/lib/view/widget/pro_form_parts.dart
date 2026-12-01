import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Bandeau de couverture (p-086 / p-089) : image locale, sinon en ligne, sinon fond neutre, avec le bouton
/// appareil photo au centre. Toute la surface est tapable.
class ProCoverPicker extends StatelessWidget {
  final File? file;
  final String? url;
  final VoidCallback onTap;
  const ProCoverPicker({super.key, this.file, this.url, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Widget? image = file != null
        ? Image.file(file!, fit: BoxFit.cover)
        : (url != null ? CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover) : null);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
        child: AspectRatio(
          aspectRatio: 333 / 130, // bandeau de p-086
          child: Stack(fit: StackFit.expand, children: [
            image ?? const ColoredBox(color: WsColor.surfaceMuted),
            Center(
              child: Container(
                width: formatWidth(40),
                height: formatWidth(40),
                decoration: const BoxDecoration(color: WsColor.white, shape: BoxShape.circle),
                child: Icon(WsGlyphs.camera, color: WsColor.navy, size: formatWidth(20)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Message sous un champ fautif (motif de `WineShare-client/lib/view/widget/profile_form.dart`).
class ProFieldError extends StatelessWidget {
  final String message;
  const ProFieldError(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: formatHeight(6)),
        child: Row(children: [
          Icon(WsGlyphs.infoCircle, color: WsColor.danger, size: formatWidth(14)),
          sw(6),
          Expanded(child: Text(message, style: WsText.regular(12, color: WsColor.danger))),
        ]),
      );
}

/// Pied collant « Publier / Modifier … » (même mise en forme que le pied de la publication client).
class ProFormFooter extends StatelessWidget {
  final String label;
  final bool enabled, loading;
  final VoidCallback onTap;

  /// Avancement de l'envoi de l'image (0 à 1) : pendant le chargement, le bouton affiche « Publication… N % ».
  final double? progress;
  const ProFormFooter({super.key, required this.label, required this.enabled, required this.loading, required this.onTap, this.progress});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(14), formatWidth(WsDimens.hPadding), formatHeight(22)),
        decoration: const BoxDecoration(color: WsColor.white, boxShadow: [BoxShadow(color: WsColor.bottomBarShadow, offset: Offset(0, -4), blurRadius: 12)]),
        child: Button(
          text: loading && progress != null ? 'app.events.form.uploading'.tr(namedArgs: {'percent': (progress! * 100).round().toString()}) : label,
          themeName: UiThemeKeys.buttonPrimary,
          enabled: enabled,
          isLoading: loading,
          onTap: onTap,
          height: formatHeight(WsDimens.publishButtonHeight),
          width: double.infinity,
          decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
          buttonTextStyle: WsText.publishButton,
        ),
      );
}

/// Galerie puis `WsImageCropper` (motif du logo de `establishment_form.dart`). `null` = abandon.
/// [title] : titre du recadrage, propre à chaque formulaire (celui de la fiche parle du logo).
/// Recadrage carré (1:1) ; le bandeau, en 333:130, en affiche la bande centrale (`BoxFit.cover`).
Future<File?> pickProCover(BuildContext context, {required String title}) async {
  final File source;
  try {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return null;
    source = File(x.path);
  } catch (_) {
    EasyLoading.showError('app.events.form.image-error'.tr());
    return null;
  }
  if (!context.mounted) return null;
  return Navigator.of(context).push<File>(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (ctx) => WsImageCropper(
      source: source,
      title: title,
      cropLabel: 'app.establishment.crop.crop'.tr(),
      rotateLabel: 'app.establishment.crop.rotate'.tr(),
      onClose: () => Navigator.of(ctx).pop(),
      onDone: (f) => Navigator.of(ctx).pop(f),
    ),
  ));
}

/// Libellé (astérisque compris) puis le contrôle — `_field` de `establishment_form.dart`.
Widget proField(String label, bool required, Widget child) => Padding(
      padding: EdgeInsets.only(bottom: formatHeight(WsDimens.estSectionGap)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [WsFieldLabel(text: label, required: required), child]),
    );

/// `_textField` de `establishment_form.dart` (`FormClassicField` au thème `UiThemeKeys.formField`),
/// plus le clavier pour les champs numériques et l'unité en [suffix] (« % », « € » de p-089 / p-090).
Widget proTextField({
  required TextEditingController controller,
  required String hint,
  required ValueChanged<String> onChanged,
  int minLines = 1,
  int maxLines = 1,
  TextCapitalization capitalization = TextCapitalization.sentences,
  TextInputType? keyboardType,
  List<TextInputFormatter>? inputFormatters,
  Widget? prefix,
  Widget? suffix,
}) =>
    FormClassicField(
      controller: controller,
      hintText: hint,
      isRequired: false,
      minLines: minLines,
      maxLines: maxLines,
      textCapitalization: capitalization,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      themeName: UiThemeKeys.formField,
      inputDecoration: prefix == null && suffix == null
          ? null
          : wsInputDecoration.copyWith(
              prefixIcon: prefix,
              prefixIconConstraints: prefix == null ? null : const BoxConstraints(),
              suffixIcon: suffix,
              suffixIconConstraints: suffix == null ? null : const BoxConstraints(),
            ),
    );

/// Champ date (et heure) des deux formulaires, sur `FormDateField` de ui_kosmos.
///
/// Le format affiché PORTE L'ANNÉE, et c'est ce champ qui le fixe, pas l'appelant : `DateTimeField`
/// (datetime_picker_formfield) renvoie à `onChanged` la valeur RELUE depuis le texte formaté. Sans année
/// elle tombait en 1970 : « Le début doit être dans le futur » sur un 30/09 choisi au sélecteur.
///
/// Libellé : un `WsFieldLabel` (astérisque rouge, comme tous les champs) posé SUR la ligne de titre que
/// `FormDateField` insère toujours (`fieldName` « » par défaut) ; posé au-dessus, il laissait cette ligne
/// vide entre lui et le champ. Même style (`WsText.fieldLabel`, thème `form_field`) et même retrait de 6,
/// donc même hauteur : le champ tombe où il tomberait sous un `WsFieldLabel`.
/// S'appuie sur la géométrie de cette ligne dans ui_kosmos (`FormFieldItem`).
class ProDateField extends StatelessWidget {
  final String label, hint;
  final bool showTime, required;
  final DateTime? value, firstDate, lastDate;

  /// Message déjà traduit, affiché sous le champ.
  final String? error;
  final ValueChanged<DateTime> onChanged;

  const ProDateField({
    super.key,
    required this.label,
    required this.hint,
    required this.showTime,
    required this.onChanged,
    this.required = true,
    this.value,
    this.firstDate,
    this.lastDate,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final last = lastDate;
    return Padding(
      padding: EdgeInsets.only(bottom: formatHeight(WsDimens.estSectionGap)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          FormDateField(
            initialValue: value,
            showTimePickerToo: showTime,
            format: showTime ? DateFormat("dd/MM/yy HH'h'mm") : DateFormat('dd/MM/yy'),
            hintText: hint,
            firstDate: firstDate,
            // Jamais avant la valeur du champ : le sélecteur exige `initialDate <= lastDate`.
            lastDate: last != null && value != null && value!.isAfter(last) ? value : last,
            // Date + heure : ni icône ni marges pleines, sinon « 30/09/26 18h00 » est coupé dans une demi-colonne
            // à 360 dp. p-086 dessine l'icône, mais pour « 14/06 19h », sans année.
            inputDecoration: showTime
                ? wsInputDecoration.copyWith(contentPadding: EdgeInsets.symmetric(horizontal: formatWidth(12), vertical: formatHeight(16)))
                : wsInputDecoration.copyWith(prefixIcon: Icon(WsGlyphs.calendar, color: WsColor.textSecondary, size: formatWidth(18))),
            onChanged: (d) {
              if (d != null) onChanged(d);
            },
          ),
          Positioned(top: 0, left: 0, right: 0, child: WsFieldLabel(text: label, required: required)),
        ]),
        if (error != null) ProFieldError(error!),
      ]),
    );
  }
}
