import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/repository/event_pro_repository.dart';
import 'package:wineshare_pro/repository/promotion_pro_repository.dart';

final eventProRepositoryProvider = Provider((_) => EventProRepository());
final promotionProRepositoryProvider = Provider((_) => PromotionProRepository());

/// Upload des images des deux formulaires (C2/C3). Même provider que côté client
/// (`WineShare-client/lib/provider/feed_provider.dart`) : `MediaStorage` est sans état.
final mediaStorageProvider = Provider((_) => MediaStorage());

/// Les évènements de l'établissement du compte, du plus proche au plus lointain (tri du
/// repository). Liste vide quand le compte n'a pas encore de fiche : ce n'est pas une erreur,
/// et c'est l'état de TOUS les comptes tant qu'aucun `ownerUid` n'est posé (T0) — l'écran
/// distingue les deux cas en regardant `myEstablishmentProvider` lui-même.
final myEventsProvider = StreamProvider.autoDispose<List<EventModel>>((ref) async* {
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) {
    yield const [];
    return;
  }
  yield* ref.watch(eventProRepositoryProvider).watchForEstablishment(establishment.id);
});

/// Les promotions de l'établissement, celle qui expire le plus tôt d'abord (tri du repository).
final myPromotionsProvider = FutureProvider.autoDispose<List<ProPromotion>>((ref) async {
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) return const [];
  return ref.watch(promotionProRepositoryProvider).forEstablishment(establishment.id);
});
