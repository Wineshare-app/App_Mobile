import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/premium_provider.dart';
import 'package:wineshare_pro/repository/premium_gateway.dart';

import '../support/fake_premium_gateway.dart';

const _active = PremiumInfo(active: true);

ProviderContainer _container(FakePremiumGateway gateway, {bool fichePremium = false}) {
  final container = ProviderContainer(overrides: [
    premiumGatewayProvider.overrideWithValue(gateway),
    myEstablishmentProvider.overrideWith((_) => EstablishmentModel(id: 'le-barav', name: 'Le Barav', premium: fichePremium)),
  ]);
  addTearDown(container.dispose);
  return container;
}

/// Laisse les providers asynchrones (fiche, flux) émettre, puis lit l'état Premium.
Future<bool> _isPremium(ProviderContainer c) async {
  final sub = c.listen(isPremiumProvider, (_, _) {});
  await c.read(myEstablishmentProvider.future);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  final value = sub.read();
  sub.close();
  return value;
}

void main() {
  group('isPremiumProvider', () {
    test('ni entitlement ni fiche Premium : faux', () async {
      expect(await _isPremium(_container(FakePremiumGateway(info: PremiumInfo.none))), isFalse);
    });

    test('sans aucune info du SDK : faux', () async {
      expect(await _isPremium(_container(FakePremiumGateway(available: false))), isFalse);
    });

    test('entitlement « premium » actif : vrai, même si la fiche ne l’est pas encore (délai du webhook)', () async {
      expect(await _isPremium(_container(FakePremiumGateway(info: _active))), isTrue);
    });

    test('fiche Premium (écrite par le serveur) : vrai, même sans entitlement', () async {
      expect(await _isPremium(_container(FakePremiumGateway(info: PremiumInfo.none), fichePremium: true)), isTrue);
    });

    test('suit le flux du SDK : l’achat l’allume, l’expiration l’éteint', () async {
      final gateway = FakePremiumGateway(info: PremiumInfo.none);
      final container = _container(gateway);
      final sub = container.listen(isPremiumProvider, (_, _) {}); // garde le provider (autoDispose) en vie
      await container.read(myEstablishmentProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isPremiumProvider), isFalse);

      gateway.emit(_active);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isPremiumProvider), isTrue);

      gateway.emit(PremiumInfo.none);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isPremiumProvider), isFalse);
      sub.close();
    });
  });

  group('syncPremiumIdentity', () {
    test('connexion : logIn(uid) ; déconnexion : logOut()', () async {
      final gateway = FakePremiumGateway();
      final uids = StreamController<String?>();
      final sub = syncPremiumIdentity(uids.stream, gateway);

      uids.add('pro1');
      uids.add(null);
      uids.add('pro2');
      await uids.close();
      await sub.asFuture<void>();

      expect(gateway.calls, ['logIn:pro1', 'logOut', 'logIn:pro2']);
    });

    test('le même uid répété n’appelle pas deux fois le SDK', () async {
      final gateway = FakePremiumGateway();
      final uids = StreamController<String?>();
      final sub = syncPremiumIdentity(uids.stream, gateway);

      uids
        ..add('pro1')
        ..add('pro1');
      await uids.close();
      await sub.asFuture<void>();

      expect(gateway.calls, ['logIn:pro1']);
    });

    test('une erreur du SDK n’interrompt pas la suite', () async {
      final gateway = _ThrowingOnce();
      final uids = StreamController<String?>();
      final sub = syncPremiumIdentity(uids.stream, gateway);

      uids
        ..add('pro1')
        ..add('pro2');
      await uids.close();
      await sub.asFuture<void>();

      expect(gateway.calls, ['logIn:pro1', 'logIn:pro2']);
    });
  });
}

class _ThrowingOnce extends FakePremiumGateway {
  bool _thrown = false;

  @override
  Future<void> logIn(String uid) async {
    await super.logIn(uid);
    if (!_thrown) {
      _thrown = true;
      throw StateError('SDK en panne');
    }
  }
}
