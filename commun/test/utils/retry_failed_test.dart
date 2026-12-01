import 'package:commun/commun.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('relance un fournisseur qui a échoué, laisse en paix celui qui a réussi, ne crée pas celui qui n\'existe pas', () async {
    var failing = 0, healthy = 0, absent = 0;
    final broken = FutureProvider.autoDispose<int>((ref) async {
      failing++;
      if (failing == 1) throw StateError('coupure');
      return failing;
    });
    final fine = FutureProvider.autoDispose<int>((ref) async => ++healthy);
    final never = FutureProvider.autoDispose<int>((ref) async => ++absent);

    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(broken, (_, _) {});
    c.listen(fine, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(c.read(broken).hasError, isTrue);

    invalidateIfFailed(c, broken);
    invalidateIfFailed(c, fine);
    invalidateIfFailed(c, never);
    await Future<void>.delayed(Duration.zero);

    expect(c.read(broken).value, 2, reason: 'le fournisseur en échec est relancé');
    expect(healthy, 1, reason: 'celui qui avait réussi n\'est pas rechargé');
    expect(absent, 0, reason: 'un fournisseur que personne n\'écoute n\'est pas créé pour rien');
  });
}
