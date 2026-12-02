import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare_pro/repository/premium_gateway.dart';

/// Point d'injection des tests : le vrai SDK RevenueCat (éteint sans clé), jamais appelé par les tests.
final premiumGatewayProvider = Provider<PremiumGateway>((_) => RevenueCatGateway.instance);

/// Abonnement vu par le SDK, en temps réel. Sans valeur tant que le SDK n'a rien émis (ou n'est pas configuré).
final premiumInfoProvider = StreamProvider<PremiumInfo>((ref) => ref.watch(premiumGatewayProvider).info);

/// Formules (Fondateur, mensuel, annuel) que le store propose, avec ses prix. Vide = rien à vendre : la page garde
/// son placeholder « Bientôt disponible ».
final premiumPlansProvider = FutureProvider.autoDispose<List<PremiumPlan>>((ref) => ref.watch(premiumGatewayProvider).plans());

/// Cause de l'absence de formule (voir [PremiumGateway.diagnose]), lue seulement quand la page n'a rien à vendre.
final premiumDiagnosticProvider = FutureProvider.autoDispose<String?>((ref) => ref.watch(premiumGatewayProvider).diagnose());
