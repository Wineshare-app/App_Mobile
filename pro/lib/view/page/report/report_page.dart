import 'package:auto_route/auto_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:package_signalement/package_signalement.dart';

/// Signalement d'un avis (spec messagerie §3.4) : `SignalPage` du package_signalement, même
/// formulaire que `ReportPage` du client ; le package écrit dans `reports`. La référence est
/// construite ici, pas par l'appelant : la carte d'avis reste testable sans Firebase.
class ReportPage extends StatelessWidget {
  final String postId;
  const ReportPage({super.key, required this.postId});

  /// Objets proposés, dans l'ordre du client (`kSignalementObjectKeys`).
  static const _objects = [
    'app.report.object.user',
    'app.report.object.content',
    'app.report.object.false-info',
    'app.report.object.impersonation',
  ];

  @override
  Widget build(BuildContext context) => SignalPage<String>(
        signalementType: SignalementType.report,
        objectReportedId: FirebaseFirestore.instance.collection(FsCollections.posts).doc(postId),
        fileType: FilePicketType.image,
        requiredFile: false,
        showRequiredFieldText: false, // texte blanc (style du bouton) sur fond crème : illisible ; les champs ont déjà leur « * »
        title: 'app.report.title'.tr(),
        subTitle: 'app.report.subtitle'.tr(),
        buttonText: 'app.report.send'.tr(),
        themeName: SignalementThemeKeys.main,
        signalementField: FieldModel<String>(
          fieldName: 'app.report.object-label'.tr(),
          items: [for (final key in _objects) FieldItemModel<String>(value: key, child: Text(key.tr()))],
        ),
        onDone: (ctx) {
          EasyLoading.showSuccess('app.report.sent'.tr());
          ctx.router.pop();
        },
      );
}
