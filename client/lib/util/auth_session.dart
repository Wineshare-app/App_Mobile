import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// Vide la session de l'app (`userProvider`) dès que Firebase Auth n'a plus d'utilisateur : Kosmos ne lit
/// `authStateChanges` qu'au lancement, un uid périmé laisserait sinon l'app se croire connectée (tickets 49, 50).
StreamSubscription<User?> clearUserWhenSignedOut(Stream<User?> authChanges, void Function() clear) =>
    authChanges.listen((user) {
      if (user == null) clear();
    });
