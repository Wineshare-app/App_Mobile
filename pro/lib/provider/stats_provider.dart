import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/repository/stats_repository.dart';
import 'package:wineshare_pro/util/stats_period.dart';

final statsRepositoryProvider = Provider((_) => StatsRepository());

/// « Maintenant » injectable : les tests figent la date.
final statsTodayProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Statistiques de la fiche du compte pour une période, en temps réel (le CDC impose le temps réel
/// sur les données dynamiques). `null` = le compte n'a pas encore de fiche.
// « Aujourd'hui » est lu une fois, à l'ouverture de l'écran.
final statsProvider = StreamProvider.autoDispose.family<StatsView?, StatsPeriod>((ref, period) async* {
  // Tous les `ref.watch` AVANT l'`await` : après, l'écran a pu être quitté et le `ref` libéré.
  final repository = ref.watch(statsRepositoryProvider);
  final now = ref.watch(statsTodayProvider)();
  final reviews = ref.watch(establishmentReviewsProvider.future);
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) {
    yield null;
    return;
  }
  // Avis comptés sur les kReviewsFetchLimit publications les plus récentes.
  final reviewDates = [for (final p in await reviews) if (p.createdAt != null) p.createdAt!];
  final today = DateTime(now.year, now.month, now.day);
  final range = rangeFor(period, today);
  yield* repository
      .watchRange(establishment.id, from: range.from, to: range.to)
      .map((docs) => buildStats(docs, period, today, reviewDates: reviewDates));
});
