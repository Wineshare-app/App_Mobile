import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/repository/reward_repository.dart';

final rewardRepositoryProvider = Provider((_) => RewardRepository());

/// Jalons de points VIP à annoncer ; vide pour un invité.
final pendingRewardsProvider = StreamProvider.autoDispose<List<PendingReward>>((ref) {
  final uid = ref.watch(userProvider.select((u) => u.user?.id));
  if (uid == null) return Stream.value(const <PendingReward>[]);
  return ref.watch(rewardRepositoryProvider).watchPending(uid);
});
