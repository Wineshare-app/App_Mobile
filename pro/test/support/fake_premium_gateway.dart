import 'dart:async';

import 'package:wineshare_pro/repository/premium_gateway.dart';

/// Passerelle factice des tests : jamais le vrai SDK ni le réseau. [calls] garde la trace des appels
/// (`logIn:uid`, `logOut`, `purchase:<formule>`, `restore`) ; [emit] joue un changement d'abonnement côté SDK.
class FakePremiumGateway implements PremiumGateway {
  FakePremiumGateway({this.available = true, this.storePlans = const [PremiumPlan(PremiumPlanKind.monthly, '46,80 €')], PremiumInfo? info})
      : _last = info;

  @override
  final bool available;

  /// Les formules de l'offre courante ; vide = le store ne propose rien.
  List<PremiumPlan> storePlans;

  /// Résultat de [purchase] : `true` acheté, `false` annulé. [purchaseError], s'il est posé, est levé à la place.
  bool purchased = true;
  Object? purchaseError;
  PremiumInfo restored = PremiumInfo.none;

  /// Si posé, [purchase] attend ce completer (pour observer l'état « en cours »).
  Completer<void>? purchaseGate;

  final calls = <String>[];
  PremiumInfo? _last;
  final _changes = StreamController<PremiumInfo>.broadcast();

  void emit(PremiumInfo info) {
    _last = info;
    _changes.add(info);
  }

  @override
  Stream<PremiumInfo> get info => Stream.multi((c) {
        final last = _last;
        if (last != null) c.add(last);
        final sub = _changes.stream.listen(c.add);
        c.onCancel = sub.cancel;
      });

  @override
  Future<void> logIn(String uid) async => calls.add('logIn:$uid');

  @override
  Future<void> logOut() async => calls.add('logOut');

  @override
  Future<List<PremiumPlan>> plans() async => available ? storePlans : const [];

  @override
  Future<String?> diagnose() async => available ? null : 'RevenueCat : clé absente de ce build (test).';

  @override
  Future<bool> purchase(PremiumPlan plan) async {
    calls.add('purchase:${plan.kind.name}');
    await purchaseGate?.future;
    final error = purchaseError;
    if (error != null) throw error;
    if (purchased) emit(const PremiumInfo(active: true, manageUrl: 'https://store.example/manage'));
    return purchased;
  }

  @override
  Future<PremiumInfo> restore() async {
    calls.add('restore');
    if (restored.active) emit(restored);
    return restored;
  }
}
