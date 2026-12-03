import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
// `intl_phone_number_input` n'est pas une dépendance directe : `PhoneNumber` (`FormPhoneNumberField.onChanged`,
// ui_kosmos) vient de là (même motif que `dartz` dans `kyb_form.dart`).
// ignore: depend_on_referenced_packages
import 'package:intl_phone_number_input/intl_phone_number_input.dart';

/// Nom du contact du compte pro (page « Mon compte »). `update` des deux seuls champs : le document `users` porte
/// aussi le pseudo (= nom de la fiche, voir `messages_provider.dart`) et la photo, qu'un `set` ou
/// `UserRepository.updateProfile` (pseudo au format client, sans espace) effacerait ou refuserait.
Future<void> updateContactName(FirebaseFirestore db, {required String uid, required String firstname, required String lastname}) =>
    db.collection(FsCollections.users).doc(uid).update({'firstname': firstname.trim(), 'lastname': lastname.trim()});

/// Numéro de téléphone du contact (page « Numéro de téléphone », Profil > Sécurité) : simple champ Firestore,
/// facultatif et JAMAIS vérifié par SMS, sans lien Firebase Auth (`linkWithCredential`/`updatePhoneNumber`
/// du skeleton). Un pro et un particulier doivent pouvoir saisir le même numéro : lié à l'identité Firebase
/// Auth, ce même numéro serait refusé sur le second compte (contrainte globale au projet, partagé entre les
/// deux apps). [number] `null` ou vide efface le numéro.
Future<void> updateContactPhone(FirebaseFirestore db, {required String uid, required PhoneNumber? number}) {
  final raw = number?.phoneNumber?.trim();
  final hasNumber = raw != null && raw.isNotEmpty;
  return db.collection(FsCollections.users).doc(uid).update({
    'phone': hasNumber ? raw : null,
    'phoneNumber': hasNumber ? {'phoneNumber': raw, 'isoCode': number!.isoCode, 'dialCode': number.dialCode} : null,
  });
}
