import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';
import 'package:wineshare/repository/search_gateway.dart';

/// Passerelle factice : répond [users] (`null` = indisponible) et note les requêtes reçues.
class _FakeGateway implements SearchGateway {
  final List<String>? users;
  final calls = <String>[];
  _FakeGateway(this.users);

  @override
  Future<List<String>?> userIds(String query) async {
    calls.add(query);
    return users;
  }

  @override
  Future<List<String>?> establishmentIds(String query) => throw UnimplementedError();

  @override
  Future<List<String>?> wineIds(String query) => throw UnimplementedError();

  @override
  Future<void> clicked({required String index, required String query, required String objectId}) async {}
}

/// Moi = `a` ; bloqué = `x`. `p` est un compte pro.
Future<(ProviderContainer, _FakeGateway)> _container(List<String>? ids, {String? me = 'a'}) async {
  final db = FakeFirebaseFirestore();
  Future<void> user(String id, String first, String last, {String? pseudo, String type = 'client'}) =>
      db.collection('users').doc(id).set({'firstname': first, 'lastname': last, if (pseudo != null) ...{'pseudo': pseudo, 'pseudoLower': pseudo.toLowerCase()}, 'userType': type});
  await user('a', 'Anna', 'Clark');
  await user('b', 'Marc', 'Dubois', pseudo: 'marc_d');
  await user('c', 'Léa', 'Martin', pseudo: 'lea.m');
  await user('x', 'Maria', 'Bloquée');
  await user('p', 'Marcel', 'Pro', type: 'pro');
  final gateway = _FakeGateway(ids);
  final c = ProviderContainer(overrides: [
    myUidProvider.overrideWithValue(me),
    blockedIdsProvider.overrideWithValue(const {'x'}),
    friendRepositoryProvider.overrideWithValue(FriendRepository(db)),
    searchGatewayProvider.overrideWithValue(gateway),
  ]);
  addTearDown(c.dispose);
  return (c, gateway);
}

Future<List<String>> _search(ProviderContainer c, String query) async =>
    [for (final p in await c.read(userSearchProvider(query).future)) p.id];

void main() {
  test('avec la passerelle : profils des identifiants reçus, dans l’ordre de pertinence, mêmes exclusions', () async {
    final (c, gateway) = await _container(['c', 'x', 'a', 'p', 'b']);

    expect(await _search(c, 'mar'), ['c', 'b']); // ni bloqué, ni moi, ni pro
    expect(gateway.calls, ['mar']);
  });

  test('« @pseudo » : l’arobase n’est pas envoyée', () async {
    final (c, gateway) = await _container(['b']);

    expect(await _search(c, '@marc'), ['b']);
    expect(gateway.calls, ['marc']);
  });

  test('passerelle indisponible (null) : recherche par préfixe d’avant, inchangée', () async {
    final (c, gateway) = await _container(null);

    // La passerelle renverrait Léa en premier ; le préfixe Firestore, lui, ne trouve que Marc.
    expect(await _search(c, 'Marc'), ['b']);
    expect(gateway.calls, ['Marc']);
  });

  test('aucun résultat côté passerelle : aucun résultat (pas de repli sur le préfixe)', () async {
    final (c, _) = await _container([]);

    expect(await _search(c, 'Marc'), isEmpty);
  });

  test('invité : aucune recherche, aucun appel', () async {
    final (c, gateway) = await _container(['b'], me: null);

    expect(await _search(c, 'marc'), isEmpty);
    expect(gateway.calls, isEmpty);
  });
}
