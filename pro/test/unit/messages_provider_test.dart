import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_firebase_security_rules/fake_firebase_security_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';

void main() {
  test('syncChatDisplayName : écrit le pseudo quand il diffère (ou est absent)', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.users).doc('pro1').set({});

    await syncChatDisplayName(db, uid: 'pro1', name: 'Le Barav');

    expect((await db.collection(FsCollections.users).doc('pro1').get()).data()!['pseudo'], 'Le Barav');
  });

  test('syncChatDisplayName : aucune écriture si le pseudo est déjà le bon', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.users).doc('pro1').set({'pseudo': 'Le Barav'});
    // Interdit toute écriture après le seed : si le garde-fou de la fonction échouait et appelait
    // `update` malgré tout, cet appel lèverait.
    db.securityRules = FakeFirebaseSecurityRules('''
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read: if true;
      allow update: if false;
    }
  }
}''');

    await syncChatDisplayName(db, uid: 'pro1', name: 'Le Barav');

    expect((await db.collection(FsCollections.users).doc('pro1').get()).data()!['pseudo'], 'Le Barav');
  });

  test('syncChatDisplayName : ne fait rien pour un nom vide', () async {
    final db = FakeFirebaseFirestore();
    // Pas de doc `users/pro1` du tout : si la fonction touchait Firestore, `get`/`update`
    // échoueraient ou créeraient un document — aucun des deux ne doit se produire.
    await syncChatDisplayName(db, uid: 'pro1', name: '   ');

    expect((await db.collection(FsCollections.users).doc('pro1').get()).exists, isFalse);
  });
}
