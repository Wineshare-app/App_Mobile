import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/config/skeleton_config.dart';
import 'package:wineshare/util/account_actions.dart';

void main() {
  // Le « ⋯ » des Paramètres contournait AccountActions : Firebase déconnecté mais userProvider non notifié (tickets 49, 50).
  test('le « ⋯ » des Paramètres > Se déconnecter passe par AccountActions.logout', () {
    expect(initSkeletonAppConfig().authentificationConfig.logoutCallback, AccountActions.logout);
  });
}
