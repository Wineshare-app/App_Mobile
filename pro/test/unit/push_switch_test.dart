import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wineshare_pro/util/push_switch.dart';

Future<(bool, String)> _run(bool newVal, {required bool applied, PermissionStatus status = PermissionStatus.granted}) async {
  final calls = <String>[];
  final result = await switchPush(
    newVal,
    apply: () async => applied,
    status: () async => status,
    redirect: () async => calls.add('redirect'),
    error: () => calls.add('error'),
  );
  return (result, calls.join(','));
}

void main() {
  test('activation réussie : rien d’affiché', () async {
    expect(await _run(true, applied: true), (true, ''));
  });

  test('désactivation : le résultat est rendu tel quel, jamais de message', () async {
    expect(await _run(false, applied: false, status: PermissionStatus.denied), (false, ''));
  });

  for (final s in [PermissionStatus.denied, PermissionStatus.permanentlyDenied]) {
    test('activation échouée, permission $s : renvoi vers les Réglages', () async {
      expect(await _run(true, applied: false, status: s), (false, 'redirect'));
    });
  }

  test('activation échouée alors que la permission est accordée (jeton) : message d’erreur', () async {
    expect(await _run(true, applied: false), (false, 'error'));
  });
}
