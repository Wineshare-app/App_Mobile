import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare/provider/blog_provider.dart';
import 'package:wineshare/provider/explore_provider.dart';

/// Au retour du réseau : relance les listes chargées une seule fois, qui ne se mettent pas à jour d'elles-mêmes. L'Explorer
/// avale les échecs de ses sources secondaires (évènements, promotions, carte des vins : listes vides sans erreur), donc il
/// est rechargé même s'il n'a pas échoué. Les flux Firestore (évènements, messages, fil), eux, reprennent par le SDK.
void refreshOnReconnect(ProviderContainer container) {
  container.invalidate(exploreDataProvider);
  container.invalidate(articlesProvider);
}
