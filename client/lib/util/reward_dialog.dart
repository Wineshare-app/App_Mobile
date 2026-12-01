import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/widgets.dart';

/// Ce qui a valu une récompense de points VIP : p-069 (photos dans N établissements), p-070 (N verres de vin).
enum RewardKind { establishments, glasses }

/// Modale « Félicitations » (p-069 / p-070). [balanceBefore] est le solde AVANT le gain ; le solde d'après s'en déduit.
Future<void> showRewardDialog(
  BuildContext context, {
  required RewardKind kind,
  required int count,
  required int points,
  required int balanceBefore,
}) {
  final (lead, accent) = switch (kind) {
    RewardKind.establishments => ('app.rewards.establishments.lead'.tr(), 'app.rewards.establishments.accent'.tr(namedArgs: {'n': '$count'})),
    RewardKind.glasses => ('app.rewards.glasses.lead'.tr(), 'app.rewards.glasses.accent'.tr(namedArgs: {'n': '$count'})),
  };
  return showWsRewardDialog(
    context,
    titleLead: lead,
    titleAccent: accent,
    titleTail: 'app.rewards.tail'.tr(),
    intro: 'app.rewards.intro'.tr(),
    points: points,
    pointsLabel: 'app.rewards.points'.tr(),
    balanceLabel: 'app.rewards.balance'.tr(),
    balanceValue: 'app.rewards.balance-value'.tr(namedArgs: {'from': '$balanceBefore', 'to': '${balanceBefore + points}'}),
    confirmLabel: 'app.rewards.ok'.tr(),
  );
}
