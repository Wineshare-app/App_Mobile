import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/widgets.dart';
import 'package:wineshare/provider/reward_provider.dart';
import 'package:wineshare/repository/reward_repository.dart';
import 'package:wineshare/util/reward_dialog.dart';

/// Annonce les jalons de points VIP (modales p-069 / p-070) dès qu'ils arrivent, un par un, puis les marque vus.
/// Posé autour du shell : la modale apparaît quel que soit l'onglet ouvert.
class RewardHost extends ConsumerStatefulWidget {
  final Widget child;
  const RewardHost({super.key, required this.child});

  @override
  ConsumerState<RewardHost> createState() => _RewardHostState();
}

class _RewardHostState extends ConsumerState<RewardHost> {
  bool _announcing = false;

  Future<void> _announce(List<PendingReward> pending) async {
    if (_announcing || pending.isEmpty) return;
    _announcing = true;
    try {
      for (final reward in pending) {
        if (!mounted) return;
        await showRewardDialog(context, kind: reward.kind, count: reward.count, points: reward.points, balanceBefore: reward.balanceBefore);
        await ref.read(rewardRepositoryProvider).markShown(reward);
      }
    } catch (e) {
      debugPrint('récompense non annoncée jusqu\'au bout: $e');
    } finally {
      _announcing = false;
    }
    // Un jalon arrivé pendant l'annonce n'a pas relancé l'écoute (on était occupé) : on regarde ce qui reste.
    final left = ref.read(pendingRewardsProvider).valueOrNull;
    if (mounted && left != null && left.isNotEmpty) _announce(left);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pendingRewardsProvider, (_, next) => next.whenData(_announce));
    return widget.child;
  }
}
