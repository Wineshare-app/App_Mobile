import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/util/account_actions.dart';

import '../support/fake_address_locator.dart';

class _NoStorage extends MediaStorage {}

void main() {
  test('à la déconnexion, la saisie de la fiche est oubliée : le compte suivant ne voit pas le texte du précédent', () {
    const barav = EstablishmentModel(id: 'le-barav', name: 'Le Barav', type: kEstTypeBar, description: 'Bar à vin nature', address: '6 rue Charles-François Dupuis', tags: ['Tranquille']);
    final c = ProviderContainer(overrides: [
      establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(FakeFirebaseFirestore())),
      mediaStorageProvider.overrideWithValue(_NoStorage()),
      addressLocatorProvider.overrideWithValue(FakeAddressLocator()),
    ]);
    addTearDown(c.dispose);
    c.read(establishmentFormControllerProvider.notifier).hydrate(barav);
    expect(c.read(establishmentFormControllerProvider).hydrated, isTrue);
    expect(c.read(establishmentFormControllerProvider).name, 'Le Barav');

    AccountActions.forgetSession(c);

    final next = c.read(establishmentFormControllerProvider);
    expect(next.hydrated, isFalse, reason: 'le formulaire repart d\'un état neuf : ses champs se sèment sur la fiche du nouveau compte');
    expect(next.name, isEmpty);
    expect(next.tags, isEmpty);
  });
}
