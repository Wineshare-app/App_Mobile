import 'package:path/path.dart' as p;

/// Dossier KYB interne :
/// document Firestore `kyb/{uid}`, pièces Storage `kyb/{uid}/{identity|kbis|license4}`.

/// Collection Firestore du dossier (id du document = uid du pro).
const String kKybCollection = 'kyb';

/// Pré-inscriptions des pros hors zone ouverte (document `proWaitlist/{uid}`).
const String kWaitlistCollection = 'proWaitlist';

/// Poids maximal d'une pièce (même plafond que les règles Storage).
const int kKybMaxBytes = 15 * 1024 * 1024;

/// Extensions proposées par le sélecteur de fichiers (celles de [kybContentType]).
const List<String> kKybExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

enum KybStatus {
  pending('PENDING'),
  approved('APPROVED'),
  rejected('REJECTED');

  /// Valeur écrite dans `kybStatus`.
  final String wire;
  const KybStatus(this.wire);

  /// `null` pour une valeur absente ou inconnue.
  static KybStatus? parse(Object? raw) {
    for (final s in values) {
      if (s.wire == raw) return s;
    }
    return null;
  }
}

/// Résultat du rattachement d'une fiche demandée (« Récupérer mon établissement »), écrit par le serveur dans `claimResult`
/// quand un administrateur valide le dossier.
enum KybClaimResult {
  attached('ATTACHED'),
  alreadyOwned('ALREADY_OWNED'),
  notFound('NOT_FOUND');

  /// Valeur écrite dans `claimResult`.
  final String wire;
  const KybClaimResult(this.wire);

  /// `null` pour une valeur absente ou inconnue.
  static KybClaimResult? parse(Object? raw) {
    for (final r in values) {
      if (r.wire == raw) return r;
    }
    return null;
  }

  /// La fiche demandée n'a pas pu être rattachée : le pro doit créer la sienne.
  bool get failed => this != attached;
}

enum KybDoc {
  identity('identity', required: true),
  kbis('kbis', required: true),
  license4('license4', required: false);

  /// Nom fixe du fichier dans Storage (sans extension : le type est dans `contentType`).
  final String fileName;
  final bool required;
  const KybDoc(this.fileName, {required this.required});
}

/// Chemin Storage exact attendu par les règles.
String kybDocPath(String uid, KybDoc doc) => '$kKybCollection/$uid/${doc.fileName}';

/// `contentType` d'après l'extension (insensible à la casse) ; `null` si le type n'est pas accepté.
String? kybContentType(String fileName) => switch (p.extension(fileName).toLowerCase()) {
      '.pdf' => 'application/pdf',
      '.jpg' || '.jpeg' => 'image/jpeg',
      '.png' => 'image/png',
      _ => null,
    };

class KybDossier {
  final String lastName, firstName, companyName;
  final String? identityDocPath, kbisDocPath, license4DocPath;
  final KybStatus? status;

  /// Motif saisi par l'administrateur (dossier refusé) ; jamais écrit par le pro.
  final String? rejectionReason;

  /// Fiche existante que le pro demande à récupérer (écrite par le pro à la soumission) ; `null` s'il crée la sienne.
  final String? claimEstablishmentId;

  /// Résultat du rattachement, écrit par le serveur à la validation du dossier ; `null` tant qu'il n'a pas eu lieu.
  final KybClaimResult? claimResult;

  const KybDossier({
    this.lastName = '',
    this.firstName = '',
    this.companyName = '',
    this.identityDocPath,
    this.kbisDocPath,
    this.license4DocPath,
    this.status,
    this.rejectionReason,
    this.claimEstablishmentId,
    this.claimResult,
  });

  /// Lecture tolérante : un champ manquant ou mal typé ne fait jamais lever.
  factory KybDossier.fromMap(Map<String, dynamic> data) => KybDossier(
        lastName: _str(data['lastName']) ?? '',
        firstName: _str(data['firstName']) ?? '',
        companyName: _str(data['companyName']) ?? '',
        identityDocPath: _str(data['identityDocPath']),
        kbisDocPath: _str(data['kbisDocPath']),
        license4DocPath: _str(data['license4DocPath']),
        status: KybStatus.parse(data['kybStatus']),
        rejectionReason: _str(data['rejectionReason']),
        claimEstablishmentId: _str(data['claimEstablishmentId']),
        claimResult: KybClaimResult.parse(data['claimResult']),
      );

  /// Chemin Storage de la pièce, `null` si elle n'a pas été envoyée.
  String? docPath(KybDoc doc) => switch (doc) {
        KybDoc.identity => identityDocPath,
        KybDoc.kbis => kbisDocPath,
        KybDoc.license4 => license4DocPath,
      };

  /// Pièces déjà envoyées. Un dossier repris sans pièces (chemins `null`) n'en a aucune.
  Set<KybDoc> get sentDocs => {for (final d in KybDoc.values) if (docPath(d) != null) d};

  static String? _str(Object? v) => v is String ? v : null;
}

enum KybFieldError { missing, invalidType, tooLarge }

/// Fichier choisi : son nom (pour le type) et son poids.
typedef KybPick = ({String name, int size});

/// Erreurs du formulaire, par champ ; un champ valide est absent.
class KybFormErrors {
  final KybFieldError? lastName, firstName, companyName;
  final Map<KybDoc, KybFieldError> docs;
  const KybFormErrors({this.lastName, this.firstName, this.companyName, this.docs = const {}});

  bool get isValid => lastName == null && firstName == null && companyName == null && docs.isEmpty;
}

/// Validation pure du formulaire. Un fichier choisi est toujours contrôlé (type puis poids), même si une pièce
/// avait déjà été envoyée ; sans fichier choisi, une pièce requise doit avoir été envoyée ([alreadySent]).
KybFormErrors validateKybForm({
  required String lastName,
  required String firstName,
  required String companyName,
  required Map<KybDoc, KybPick> picked,
  required Set<KybDoc> alreadySent,
}) {
  KybFieldError? text(String v) => v.trim().isEmpty ? KybFieldError.missing : null;
  final docs = <KybDoc, KybFieldError>{};
  for (final doc in KybDoc.values) {
    final file = picked[doc];
    final KybFieldError? error;
    if (file != null) {
      error = kybContentType(file.name) == null
          ? KybFieldError.invalidType
          : file.size > kKybMaxBytes
              ? KybFieldError.tooLarge
              : null;
    } else {
      error = doc.required && !alreadySent.contains(doc) ? KybFieldError.missing : null;
    }
    if (error != null) docs[doc] = error;
  }
  return KybFormErrors(lastName: text(lastName), firstName: text(firstName), companyName: text(companyName), docs: docs);
}
