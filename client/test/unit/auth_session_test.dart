import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/auth_session.dart';

class _FakeUser implements User {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('la session est vidée quand l\'utilisateur Firebase devient nul, pas quand il reste connecté', () async {
    final auth = StreamController<User?>();
    var cleared = 0;
    final sub = clearUserWhenSignedOut(auth.stream, () => cleared++);
    addTearDown(sub.cancel);

    auth.add(_FakeUser());
    await Future<void>.delayed(Duration.zero);
    expect(cleared, 0);

    auth.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(cleared, 1);
  });
}
