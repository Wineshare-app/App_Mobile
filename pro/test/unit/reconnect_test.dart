import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/util/reconnect.dart';

void main() {
  test('au retour du réseau, les listes du pro sont rechargées ; la fiche seulement si elle avait échoué', () async {
    var events = 0, promotions = 0, fiche = 0;
    final c = ProviderContainer(overrides: [
      myEventsProvider.overrideWith((ref) {
        events++;
        return Stream.value(const <EventModel>[]);
      }),
      myPromotionsProvider.overrideWith((ref) async {
        promotions++;
        return const <ProPromotion>[];
      }),
      myEstablishmentProvider.overrideWith((ref) async {
        fiche++;
        if (fiche == 1) throw StateError('coupure');
        return null;
      }),
    ]);
    addTearDown(c.dispose);
    c.listen(myEventsProvider, (_, _) {});
    c.listen(myPromotionsProvider, (_, _) {});
    c.listen(myEstablishmentProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect((events, promotions, fiche), (1, 1, 1));

    refreshOnReconnect(c);
    await Future<void>.delayed(Duration.zero);
    expect((events, promotions, fiche), (2, 2, 2), reason: 'la fiche avait échoué : relancée');

    refreshOnReconnect(c);
    await Future<void>.delayed(Duration.zero);
    expect((events, promotions, fiche), (3, 3, 2), reason: 'la fiche a réussi : on n\'y touche plus (un formulaire peut être ouvert)');
  });
}
