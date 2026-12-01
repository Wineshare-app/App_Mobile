import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:package_signalement/package_signalement.dart';

/// {@category Controller}
/// {@subCategory Report}
///
/// Ce controller permet d'intéragir avec les signalements
/// depuis FirebaseFirestore.
///
/// - [createReport] : Permet de créer un signalement.
/// - [getAllReports] : Permet de récupérer tous les signalements.
///
abstract class ReportController {
  /// Permet de créer un signalement.
  static Future<void> createReport(
    String? reportDocumentId, {
    required SignalementType type,
    required String reporterId,
    required DocumentReference objectReportedId,
    List<String> categories = const [],
    String description = '',
    List<String>? files,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final payload = {
        "fromId": FirebaseFirestore.instance.doc("users/$reporterId"),
        "objectReported": objectReportedId,
        "type": enumToString(type),
        "sendAt": FieldValue.serverTimestamp(),
        "categories": categories,
        "description": description,
        "metadata": metadata,
        "files": files,
      };
      final ref = FirebaseFirestore.instance.collection("reports");

      if (reportDocumentId != null) {
        await ref.doc(reportDocumentId).set(payload);
      } else {
        await ref.add(payload);
      }
    } catch (e) {
      printExcept(e);
    }
  }

  /// Permet de récupérer tous les signalements.
  static Stream<List<ReportModel>> getAllReports() {
    return FirebaseFirestore.instance.collection("reports").snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => ReportModel.fromJson(doc.data())).toList(),
        );
  }
}
