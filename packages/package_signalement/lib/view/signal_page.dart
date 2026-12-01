import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:package_signalement/package_signalement.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// {@category Widget}
/// {@subCategory Report}
///
/// Ce widget permet d'afficher une page de signalement
/// ou d'annulation.
///
/// Veuillez noter que pour l'utiliser vous devez forcément passer
/// par un psuh de route, que ce soit via
/// `AutoRouter.of(context).push(...)` ou
/// `Navigator.of(context).push(...)`.
///
/// Exemple:
///
/// ![Exemple de signalement](../../images/report/report_example.png)
///
/// ```dart
/// SignalPage(
///   title: "Example",
///   subTitle: "YAY",
///   filePickerTitle: "package.signalement.filePicker.title".tr(),
///   textAreaTitle: "package.signalement.description.title".tr(),
///   buttonText: "utils.submit".tr(),
///   signalementType: SignalementType.report,
///   signalementField: FieldModel<String>(
///     items: [
///       FieldItemModel(
///         child: const Text("1"),
///         value: "1",
///         childField: FieldModel(
///           fieldName: "Exemple 2",
///           items: [
///             FieldItemModel(child: const Text("4"), value: "4"),
///             FieldItemModel(
///               child: const Text("5"),
///               value: "5",
///               childField: FieldModel(
///                 items: [
///                   FieldItemModel(child: const Text("7"), value: "7"),
///                   FieldItemModel(child: const Text("8"), value: "8"),
///                 ],
///                 fieldName: "Exemple 3",
///               ),
///             ),
///             FieldItemModel(
///               child: const Text("6"),
///               value: "6",
///             ),
///           ],
///         ),
///       ),
///       FieldItemModel(child: const Text("2"), value: "2"),
///       FieldItemModel(child: const Text("3"), value: "3"),
///     ],
///     fieldName: "Exemple 1",
///   ),
/// )
/// ```
///
/// Vous pouvez customiser le thème du Widget en utilisant un
/// [KosmosSignalThemeData] via la clé "signal_theme" (par défaut).
///
/// enum to define inputType
enum FilePicketType { image, file }

class SignalPage<T> extends StatefulHookConsumerWidget {
  final SignalementType signalementType;
  final FieldModel<T> signalementField;
  final DocumentReference objectReportedId;
  final bool isExpandedDropdown;
  final bool showHeader;
  final bool enableDescArea;
  final bool enableFilePicker;
  final FilePicketType fileType;
  final bool requiredFile;

  final bool enableWarningOnDropdown;
  final Widget? dropDownprefix;
  final bool showRequiredFieldText;

  final FutureOr<void> Function(List<FieldItemModel<T>>, String?,
      List<PlatformFile>?, List<Either<PlatformFile, XFile>> images)? onSubmit;

  final Function(BuildContext)? onDone;

  /// Action lors du clic sur le bouton de retour, par défaut AutoRouter.of(_).pop()
  final VoidCallback? onPressBack;

  final String? title;
  final String? subTitle;
  final Widget? preButtonWidget;
  final String? buttonText;
  final Widget? buttonChild;

  /// field information
  final String? textAreaTitle;
  final String? filePickerTitle;

  /// Theme
  final String? themeName;
  final KosmosSignalThemeData? theme;

  const SignalPage({
    super.key,
    required this.signalementType,
    required this.signalementField,
    required this.objectReportedId,
    this.requiredFile = true,
    this.showHeader = true,
    this.isExpandedDropdown = true,
    this.enableDescArea = true,
    this.showRequiredFieldText = true,
    this.enableFilePicker = true,
    this.fileType = FilePicketType.file,
    this.onPressBack,
    this.title,
    this.subTitle,
    this.onSubmit,
    this.preButtonWidget,
    this.buttonChild,
    this.buttonText,
    this.textAreaTitle,
    this.filePickerTitle,
    this.enableWarningOnDropdown = true,
    this.dropDownprefix,
    this.onDone,

    /// Theme
    this.theme,
    this.themeName,
  }) : assert(buttonChild != null || buttonText != null,
            "You must provide a buttonChild or a buttonText");

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SignalPageState<T>();
}

class _SignalPageState<T> extends ConsumerState<SignalPage<T>> {
  

  final List<FieldItemModel<T>> _activeDropdownFields = [];
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String _desc = "";
  List<PlatformFile> _files = [];
  List<Either<PlatformFile, XFile>> images = [];

  @override
  Widget build(BuildContext context) {
    final KosmosSignalThemeData themeData = loadThemeData(widget.theme,
      widget.themeName ?? "signal_theme", () => kKosmosSignalThemeData,
      isDark: ref.watch(isDarkModeProvider).isDarkMode,
      );
    
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: themeData.backgroundColor,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        primary: true,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showHeader) ...[
                SizedBox(
                    height:
                        MediaQuery.of(context).padding.top + formatHeight(12)),
                ButtonBack(
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(27.5)),
                  onTap: () => widget.onPressBack != null
                      ? widget.onPressBack!.call()
                      : AutoRouter.of(context).pop(),
                ),
                sh(27),
              ],
              Padding(
                padding: EdgeInsets.symmetric(horizontal: formatWidth(27.5)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.title != null)
                      Text(widget.title!, style: themeData.titleTextStyle),
                    if (widget.subTitle != null) ...[
                      sh(5),
                      Text(widget.subTitle!,
                          style: themeData.subTitleTextStyle),
                    ],
                    sh(20),
                    ..._generateForm(context, themeData),
                    sh(30),
                    if (widget.preButtonWidget != null) ...[
                      widget.preButtonWidget!,
                      sh(22),
                    ],
                    Center(
                      child: Button(
                        height: formatHeight(54),
                        text: widget.buttonText,
                        child: widget.buttonChild,
                        onTap: () async {
                          if (!(_formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                      
                          if (widget.onSubmit != null) {
                            return await widget.onSubmit!(
                                _activeDropdownFields, _desc, _files, images);
                          }
                      
                          await _handleSignal(context);
                          if (widget.onDone != null) {
                            // ignore: use_build_context_synchronously
                            widget.onDone?.call(context);
                            return;
                          }
                          if (context.mounted) {
                            widget.onPressBack != null
                                ? widget.onPressBack!.call()
                                : AutoRouter.of(context).pop();
                          }
                        },
                      ),
                    ),
                    if (widget.showRequiredFieldText) ...[
                      sh(13),
                      Center(
                        child: Text(
                          "utils.mandatory-fields".tr(),
                          textAlign: TextAlign.center,
                          style: themeData.postButtonStyle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                  height:
                      MediaQuery.of(context).padding.bottom + formatHeight(12)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _generateForm(BuildContext context, KosmosSignalThemeData themeData) {
    List<Widget> ret = [];

    ret.add(
      FormDropDownField<T>(
        themeName: themeData.fieldThemeName,
        isExpanded: widget.isExpandedDropdown,
        fieldName: widget.signalementField.fieldName,
        hintText: "utils.choose".tr(),
        isRequired: true,
        prefix: widget.dropDownprefix,
        isWarningPrefix: widget.enableWarningOnDropdown,
        items: widget.signalementField.items
            .map((e) => DropdownMenuItem<T>(
                key: Key(e.value.toString()), value: e.value, child: e.child))
            .toList(),
        onChanged: (val) {
          final v = widget.signalementField.items
              .firstWhereOrNull((p0) => p0.value == val);
          if (v == null) return;
          ret.clear();
          _activeDropdownFields.clear();
          _activeDropdownFields.add(v);
          setState(() {});
        },
        validator: widget.signalementField.validator ??
            (val) => FieldValidator.fieldNotEmpty(val?.toString()),
      ),
    );

    if (_activeDropdownFields.isNotEmpty) {
      for (final item in _activeDropdownFields) {
        final index = _activeDropdownFields.indexOf(item);
        if (item.childField != null) {
          ret.add(sh(21));
          ret.add(
            FormDropDownField<T>(
              themeName: themeData.fieldThemeName,
              dropDownKey: Key(_activeDropdownFields.first.value.toString()),
              isExpanded: widget.isExpandedDropdown,
              fieldName: item.childField!.fieldName,
              hintText: "utils.choose".tr(),
              isRequired: true,
              prefix: widget.dropDownprefix,
              isWarningPrefix: widget.enableWarningOnDropdown,
              items: _activeDropdownFields.isEmpty
                  ? []
                  : [
                      ...item.childField!.items.map((e) => DropdownMenuItem<T>(
                          key: Key(e.value.toString()),
                          value: e.value,
                          child: e.child))
                    ],
              onChanged: (val) {
                FieldItemModel<T>? v = _activeDropdownFields[index]
                    .childField!
                    .items
                    .firstWhereOrNull((p0) => p0.value == val);
                if (v == null) return;
                if (index + 2 == _activeDropdownFields.length &&
                    v == _activeDropdownFields[index + 1]) {
                  return;
                }
                _activeDropdownFields.removeRange(
                    index + 1, _activeDropdownFields.length);
                _activeDropdownFields.add(v);
                setState(() {});
              },
              validator: item.childField?.validator ??
                  (val) => FieldValidator.fieldNotEmpty(val?.toString()),
            ),
          );
        }
      }
    }

    if (widget.enableDescArea) {
      ret.add(sh(21));
      ret.add(
        FormTextAreaField(
          themeName: themeData.fieldThemeName,
          maxLines: 8,
          fieldName: widget.textAreaTitle,
          hintText: "package.field.textarea.hint".tr(),
          isRequired: widget.signalementType == SignalementType.cancellation ||
              widget.signalementType == SignalementType.other,
          onChanged: (val) => _desc = val,
          validator: (val) =>
              (widget.signalementType == SignalementType.cancellation ||
                      widget.signalementType == SignalementType.other)
                  ? FieldValidator.fieldNotEmpty(val)
                  : null,
        ),
      );
    }

    if (widget.enableFilePicker) {
      ret.add(sh(21));
      if (widget.fileType == FilePicketType.image) {
        ret.add(
          FormImagePickerField(
            themeName: themeData.fieldThemeName,
            fieldName: widget.filePickerTitle,
            isRequired: widget.requiredFile,
            onChanged: (val) => images = val,
            validator: (val) => !widget.requiredFile
                ? null
                : FieldValidator.validListNotEmpty(val),
          ),
        );
      } else if (widget.fileType == FilePicketType.file) {
        ret.add(
          FormFilePickerField(
              themeName: themeData.fieldThemeName,
              fieldName: widget.filePickerTitle,
              isRequired: widget.requiredFile,
              allowMultiple: true,
              onChanged: (val) => _files = val,
              validator: (val) => !widget.requiredFile
                  ? null
                  : FieldValidator.validListNotEmpty(val)),
        );
      }
    }

    return ret;
  }

  Future<void> _handleSignal(BuildContext context) async {
    List<String> uploadedFiles = [];
    final DocumentReference<Map<String, dynamic>> ref =
        FirebaseFirestore.instance.collection("reports").doc();

    if (_files.isNotEmpty && widget.fileType == FilePicketType.file) {
      for (final file in _files) {
        final uploadFileUrl =
            await ImageFileController.uploadPlatformFileToFirebaseStorage(file,
                "reports/${enumToString(widget.signalementType)}/${file.path?.split("/").last ?? "unknown_file"}");
        if (uploadFileUrl == null) break;
        uploadedFiles.add(uploadFileUrl);
      }
    } else if (images.isNotEmpty && widget.fileType == FilePicketType.image) {
      for (final image in images) {
        // handle either
        if (image.isLeft()) {
          // handle either and fold only left

          final pic = image.fold<PlatformFile?>((l) => l, (r) => null);
          if (pic == null) continue;
          final uploadFileUrl =
              await ImageFileController.uploadPlatformFileToFirebaseStorage(pic,
                  "reports/${enumToString(widget.signalementType)}/${pic.path?.split("/").last ?? "unknown_file"}");
          if (uploadFileUrl == null) break;
          uploadedFiles.add(uploadFileUrl);
        } else if (image.isRight()) {
          // handle either and fold only right
          final pic = image.fold<XFile?>((l) => null, (r) => r);
          if (pic == null) continue;

          final uploadFileUrl =
              await ImageFileController.uploadFileToFirebaseStorage(pic,
                  "reports/${enumToString(widget.signalementType)}/${pic.path.split("/").last}");
          if (uploadFileUrl == null) break;
          uploadedFiles.add(uploadFileUrl);
        }
      }
    }

    await ReportController.createReport(
      ref.id,
      type: widget.signalementType,
      reporterId: FirebaseAuth.instance.currentUser!.uid,
      objectReportedId: widget.objectReportedId,
      description: _desc,
      files: uploadedFiles,
      categories: _activeDropdownFields.map((e) => e.value.toString()).toList(),
    );
  }
}
