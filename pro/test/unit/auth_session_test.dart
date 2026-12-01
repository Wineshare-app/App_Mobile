import 'dart:async';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/auth_session_provider.dart';

class _Users extends UserProvider {
  _Users() : super(fromJson: (_, _) => null);
  int clears = 0;
  @override
  void clear([bool notify = true]) => clears++;
}

class _FakeUser extends Fake implements User {}

void main() {
  test('quand la session Firebase disparaît ailleurs, userProvider est vidé ; une session présente ne le vide pas', () async {
    final auth = StreamController<User?>();
    final users = _Users();
    final c = ProviderContainer(overrides: [
      authUserProvider.overrideWithValue(auth.stream),
      userProvider.overrideWith((_) => users),
    ]);
    addTearDown(() async {
      c.dispose();
      await auth.close();
    });
    c.read(authSessionSyncProvider);

    auth.add(_FakeUser());
    await Future<void>.delayed(Duration.zero);
    expect(users.clears, 0);

    auth.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(users.clears, 1);
  });
}
