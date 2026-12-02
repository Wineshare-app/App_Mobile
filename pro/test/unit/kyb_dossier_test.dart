import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';

KybFormErrors _validate({
  String lastName = 'Dupont',
  String firstName = 'Marie',
  String companyName = 'Le Barav SAS',
  Map<KybDoc, KybPick> picked = const {
    KybDoc.identity: (name: 'cni.pdf', size: 1000),
    KybDoc.kbis: (name: 'kbis.png', size: 1000),
  },
  Set<KybDoc> alreadySent = const {},
}) =>
    validateKybForm(lastName: lastName, firstName: firstName, companyName: companyName, picked: picked, alreadySent: alreadySent);

void main() {
  group('KybStatus', () {
    test('lit PENDING, APPROVED et REJECTED', () {
      expect(KybStatus.parse('PENDING'), KybStatus.pending);
      expect(KybStatus.parse('APPROVED'), KybStatus.approved);
      expect(KybStatus.parse('REJECTED'), KybStatus.rejected);
    });

    test('valeur inconnue, absente ou mal typée : null', () {
      expect(KybStatus.parse('approved'), isNull);
      expect(KybStatus.parse('DONE'), isNull);
      expect(KybStatus.parse(null), isNull);
      expect(KybStatus.parse(3), isNull);
    });

    test('la valeur écrite est celle des règles', () {
      expect(KybStatus.pending.wire, 'PENDING');
    });
  });

  group('KybDoc et chemins', () {
    test('pièce d’identité et KBIS requis, licence IV facultative', () {
      expect(KybDoc.identity.required, isTrue);
      expect(KybDoc.kbis.required, isTrue);
      expect(KybDoc.license4.required, isFalse);
    });

    test('kybDocPath : chemins exacts, sans extension', () {
      expect(kybDocPath('u1', KybDoc.identity), 'kyb/u1/identity');
      expect(kybDocPath('u1', KybDoc.kbis), 'kyb/u1/kbis');
      expect(kybDocPath('u1', KybDoc.license4), 'kyb/u1/license4');
    });

    test('plafond de 15 Mo', () {
      expect(kKybMaxBytes, 15 * 1024 * 1024);
    });
  });

  group('kybContentType', () {
    test('pdf, jpg, jpeg et png, sans tenir compte de la casse', () {
      expect(kybContentType('piece.pdf'), 'application/pdf');
      expect(kybContentType('PIECE.PDF'), 'application/pdf');
      expect(kybContentType('photo.jpg'), 'image/jpeg');
      expect(kybContentType('photo.JPEG'), 'image/jpeg');
      expect(kybContentType('scan.Png'), 'image/png');
    });

    test('chemin complet : seule l’extension du fichier compte', () {
      expect(kybContentType('/tmp/cache/scan.final.pdf'), 'application/pdf');
      expect(kybContentType('/tmp/dossier.pdf/fichier'), isNull);
    });

    test('autre type ou pas d’extension : null', () {
      expect(kybContentType('photo.heic'), isNull);
      expect(kybContentType('note.txt'), isNull);
      expect(kybContentType('archive.pdf.exe'), isNull);
      expect(kybContentType('sans-extension'), isNull);
      expect(kybContentType(''), isNull);
    });
  });

  group('KybDossier.fromMap', () {
    test('dossier complet', () {
      final d = KybDossier.fromMap(const {
        'lastName': 'Dupont',
        'firstName': 'Marie',
        'companyName': 'Le Barav SAS',
        'identityDocPath': 'kyb/u1/identity',
        'kbisDocPath': 'kyb/u1/kbis',
        'license4DocPath': 'kyb/u1/license4',
        'kybStatus': 'REJECTED',
        'rejectionReason': 'KBIS illisible',
      });
      expect(d.lastName, 'Dupont');
      expect(d.firstName, 'Marie');
      expect(d.companyName, 'Le Barav SAS');
      expect(d.identityDocPath, 'kyb/u1/identity');
      expect(d.kbisDocPath, 'kyb/u1/kbis');
      expect(d.license4DocPath, 'kyb/u1/license4');
      expect(d.status, KybStatus.rejected);
      expect(d.rejectionReason, 'KBIS illisible');
      expect(d.sentDocs, {KybDoc.identity, KybDoc.kbis, KybDoc.license4});
    });

    test('demande de récupération et son résultat : lus, valeurs inconnues ignorées', () {
      final d = KybDossier.fromMap(const {'kybStatus': 'APPROVED', 'claimEstablishmentId': 'est1', 'claimResult': 'ALREADY_OWNED'});
      expect(d.claimEstablishmentId, 'est1');
      expect(d.claimResult, KybClaimResult.alreadyOwned);
      expect(d.claimResult!.failed, isTrue);
      final other = KybDossier.fromMap(const {'claimEstablishmentId': 42, 'claimResult': 'AUTRE'});
      expect(other.claimEstablishmentId, isNull);
      expect(other.claimResult, isNull);
      expect(KybClaimResult.attached.failed, isFalse);
      expect(KybClaimResult.notFound.failed, isTrue);
    });

    test('licence et motif absents : null ; pièces envoyées = celles qui ont un chemin', () {
      final d = KybDossier.fromMap(const {
        'lastName': 'Dupont',
        'firstName': 'Marie',
        'companyName': 'Le Barav SAS',
        'identityDocPath': 'kyb/u1/identity',
        'kbisDocPath': 'kyb/u1/kbis',
        'license4DocPath': null,
        'kybStatus': 'PENDING',
        'rejectionReason': null,
      });
      expect(d.license4DocPath, isNull);
      expect(d.rejectionReason, isNull);
      expect(d.status, KybStatus.pending);
      expect(d.sentDocs, {KybDoc.identity, KybDoc.kbis});
    });

    test('dossier repris sans pièces (chemins null) : aucune pièce envoyée', () {
      final d = KybDossier.fromMap(const {
        'lastName': 'Dupont',
        'firstName': 'Marie',
        'companyName': 'Le Barav',
        'identityDocPath': null,
        'kbisDocPath': null,
        'license4DocPath': null,
        'kybStatus': 'APPROVED',
        'migrated': true,
      });
      expect(d.status, KybStatus.approved);
      expect(d.sentDocs, isEmpty);
    });

    test('champs absents ou mal typés : texte vide, statut null, jamais d’exception', () {
      final d = KybDossier.fromMap(const {'lastName': 4, 'kybStatus': 'DONE'});
      expect(d.lastName, '');
      expect(d.firstName, '');
      expect(d.companyName, '');
      expect(d.status, isNull);
      expect(d.sentDocs, isEmpty);
    });
  });

  group('validateKybForm', () {
    test('formulaire complet : aucune erreur', () {
      expect(_validate().isValid, isTrue);
    });

    test('nom, prénom, raison sociale : requis, un blanc ne compte pas', () {
      final e = _validate(lastName: '   ', firstName: '', companyName: ' \n ');
      expect(e.lastName, KybFieldError.missing);
      expect(e.firstName, KybFieldError.missing);
      expect(e.companyName, KybFieldError.missing);
      expect(e.isValid, isFalse);
    });

    test('une seule erreur à la fois : seul le champ vide est signalé', () {
      final e = _validate(firstName: '');
      expect(e.firstName, KybFieldError.missing);
      expect(e.lastName, isNull);
      expect(e.companyName, isNull);
      expect(e.docs, isEmpty);
    });

    test('pièce d’identité et KBIS requis quand rien n’est choisi ni envoyé', () {
      final e = _validate(picked: const {});
      expect(e.docs, {KybDoc.identity: KybFieldError.missing, KybDoc.kbis: KybFieldError.missing});
    });

    test('pièce déjà envoyée : acceptée sans nouveau fichier', () {
      final e = _validate(picked: const {}, alreadySent: {KybDoc.identity, KybDoc.kbis});
      expect(e.isValid, isTrue);
    });

    test('pièce déjà envoyée pour une seule des deux : l’autre reste requise', () {
      final e = _validate(
        picked: const {KybDoc.kbis: (name: 'kbis.pdf', size: 10)},
        alreadySent: {KybDoc.identity},
      );
      expect(e.isValid, isTrue);
      final f = _validate(picked: const {}, alreadySent: {KybDoc.identity});
      expect(f.docs, {KybDoc.kbis: KybFieldError.missing});
    });

    test('licence IV : facultative', () {
      expect(_validate().docs.containsKey(KybDoc.license4), isFalse);
    });

    test('type refusé, y compris pour la licence IV, et même si la pièce a déjà été envoyée', () {
      final e = _validate(
        picked: const {
          KybDoc.identity: (name: 'cni.heic', size: 10),
          KybDoc.kbis: (name: 'kbis.pdf', size: 10),
          KybDoc.license4: (name: 'licence.docx', size: 10),
        },
        alreadySent: {KybDoc.identity},
      );
      expect(e.docs, {KybDoc.identity: KybFieldError.invalidType, KybDoc.license4: KybFieldError.invalidType});
    });

    test('extension acceptée sans tenir compte de la casse', () {
      final e = _validate(picked: const {
        KybDoc.identity: (name: 'CNI.JPG', size: 10),
        KybDoc.kbis: (name: 'kbis.Jpeg', size: 10),
        KybDoc.license4: (name: 'licence.PNG', size: 10),
      });
      expect(e.isValid, isTrue);
    });

    test('fichier trop gros : refusé au-delà de 15 Mo, accepté à 15 Mo pile', () {
      final over = _validate(picked: const {
        KybDoc.identity: (name: 'cni.pdf', size: kKybMaxBytes + 1),
        KybDoc.kbis: (name: 'kbis.pdf', size: kKybMaxBytes),
      });
      expect(over.docs, {KybDoc.identity: KybFieldError.tooLarge});
    });

    test('type et taille fautifs : le type est signalé', () {
      final e = _validate(picked: const {
        KybDoc.identity: (name: 'cni.zip', size: kKybMaxBytes + 1),
        KybDoc.kbis: (name: 'kbis.pdf', size: 1),
      });
      expect(e.docs, {KybDoc.identity: KybFieldError.invalidType});
    });
  });
}
