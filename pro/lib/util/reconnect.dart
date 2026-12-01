import 'package:commun/commun.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';

/// Au retour du réseau : relance les listes chargées une seule fois (évènements, promotions, vins, avis), qui ne se mettent
/// pas à jour d'elles-mêmes. La fiche n'est relancée que si elle avait échoué : la recharger pendant une saisie ferait
/// clignoter le formulaire. Les flux Firestore (carte des vins, messages) reprennent par le SDK.
void refreshOnReconnect(ProviderContainer container) {
  for (final provider in <ProviderBase<Object?>>[
    myEventsProvider,
    myPromotionsProvider,
    myWinesProvider,
    myReviewsProvider,
    establishmentReviewsProvider,
    reviewsThisMonthProvider,
  ]) {
    container.invalidate(provider);
  }
  invalidateIfFailed(container, myEstablishmentProvider);
}
