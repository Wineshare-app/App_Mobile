import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';

/// Lit [isPremiumProvider] une fois la fiche chargée ; [fiche] `null` = compte sans fiche.
/// [live] : la valeur du flux ; `null` = il n'a encore rien dit.
Future<bool> _isPremium(EstablishmentModel? fiche, {bool? live}) async {
  final container = ProviderContainer(overrides: [
    myEstablishmentProvider.overrideWith((_) => fiche),
    premiumStatusProvider.overrideWith((_) => live == null ? const Stream.empty() : Stream.value(live)),
  ]);
  addTearDown(container.dispose);
  final sub = container.listen(isPremiumProvider, (_, _) {}); // garde le provider (autoDispose) en vie
  await container.read(myEstablishmentProvider.future);
  await Future<void>.delayed(Duration.zero);
  final value = sub.read();
  sub.close();
  return value;
}

void main() {
  group('isPremiumProvider', () {
    test('fiche Premium (posée par le serveur après l’abonnement sur le site) : vrai', () async {
      expect(await _isPremium(EstablishmentModel(id: 'le-barav', name: 'Le Barav', premium: true)), isTrue);
    });

    test('fiche non Premium : faux', () async {
      expect(await _isPremium(EstablishmentModel(id: 'le-barav', name: 'Le Barav')), isFalse);
    });

    test('le flux l’emporte sur la fiche lue une fois : paiement ou expiration sans relancer l’app', () async {
      final fiche = EstablishmentModel(id: 'le-barav', name: 'Le Barav');
      expect(await _isPremium(fiche, live: true), isTrue);
      expect(await _isPremium(fiche.copyWith(premium: true), live: false), isFalse);
    });

    test('compte sans fiche : faux', () async {
      expect(await _isPremium(null), isFalse);
    });
  });
}
