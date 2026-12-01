import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Relance [provider] seulement s'il existe et qu'il a échoué (typiquement pendant une coupure réseau). Un fournisseur qui a
/// réussi n'est pas rechargé, et un fournisseur que personne n'écoute n'est pas créé pour rien : un écran de saisie ne doit
/// pas clignoter parce que le réseau revient.
void invalidateIfFailed(ProviderContainer container, ProviderBase<AsyncValue<Object?>> provider) {
  if (container.exists(provider) && container.read(provider).hasError) container.invalidate(provider);
}
