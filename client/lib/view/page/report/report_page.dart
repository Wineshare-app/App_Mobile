import 'package:auto_route/auto_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:package_signalement/package_signalement.dart';
import 'package:wineshare/config/signalement.config.dart';

enum ReportKind { post, user, comment, establishment }

/// p.22-24 : formulaire du package_signalement (objet, description, pièce jointe) ; écrit dans `reports`.
class ReportPage extends StatelessWidget {
  final DocumentReference objectRef;
  final ReportKind kind;
  const ReportPage({super.key, required this.objectRef, required this.kind});

  @override
  Widget build(BuildContext context) => SignalPage<String>(
        signalementType: SignalementType.report,
        objectReportedId: objectRef,
        fileType: FilePicketType.image,
        requiredFile: false,
        showRequiredFieldText: false, // texte blanc (style du bouton) sur fond crème : illisible ; les champs ont déjà leur « * »
        title: 'app.report.title'.tr(),
        subTitle: 'app.report.subtitle'.tr(),
        buttonText: 'app.report.send'.tr(),
        themeName: SignalementThemeKeys.main,
        signalementField: FieldModel<String>(
          fieldName: 'app.report.object-label'.tr(),
          items: [for (final key in kSignalementObjectKeys) FieldItemModel<String>(value: key, child: Text(key.tr()))],
        ),
        onDone: (ctx) {
          EasyLoading.showSuccess('app.report.sent'.tr());
          ctx.router.pop();
        },
      );
}
