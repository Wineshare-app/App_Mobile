import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/util/account_actions.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_claim.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_form.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_region.dart';

/// Vérification KYB (route racine `kyb`, sans garde : la `KybGuard` de `app` y envoie tant que le dossier n'est pas
/// `APPROVED`). Suit `kybDossierProvider` : choix « récupérer ma fiche » ou « créer ma fiche » puis formulaire (aucun
/// dossier), attente (`PENDING`), refus et nouvelle soumission (`REJECTED`), retour à l'app (`APPROVED`). Un dossier validé
/// qui demandait une fiche attend son rattachement (écrit par le serveur dans `claimResult`) avant de rendre la main : sinon le
/// pro arriverait sur la création d'une fiche en double. « Se déconnecter » est toujours là : sans lui, un pro en attente
/// serait enfermé.
class KybPage extends ConsumerStatefulWidget {
  const KybPage({super.key});

  @override
  ConsumerState<KybPage> createState() => _KybPageState();
}

class _KybPageState extends ConsumerState<KybPage> {
  /// Le retour à l'app est déjà demandé : une seule fois, même si le flux ré-émet.
  bool _left = false;

  /// « Soumettre à nouveau » a été touché : le formulaire prérempli remplace l'écran de refus.
  bool _resubmitting = false;

  /// Écran d'un pro sans dossier : le choix, la recherche de la fiche à récupérer, ou le formulaire.
  _Step _step = _Step.choose;

  /// Fiche choisie à récupérer (étape [_Step.claim]) ; `null` tant que le pro n'a pas choisi.
  EstablishmentModel? _claim;

  /// Code postal de l'établissement, validé dans une zone ouverte ; `null` tant que le pro n'a pas passé [KybRegionGate].
  String? _postalCode;

  @override
  Widget build(BuildContext context) {
    ref.listen(kybDossierProvider, (_, next) {
      // Pas pendant un rechargement : Riverpod y garde la valeur précédente, qui pourrait être celle d'un autre compte.
      if (next.isLoading) return;
      final dossier = next.valueOrNull;
      final status = dossier?.status;
      if (status == KybStatus.approved && _mayLeave(dossier!)) _leave();
      if (status != null && status != KybStatus.rejected) _resubmitting = false;
    });
    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
            child: const Align(alignment: Alignment.centerRight, child: _LogoutLink()),
          ),
          Expanded(
            child: ref.watch(kybDossierProvider).when(
                  skipLoadingOnRefresh: false,
                  loading: () => const _Loading(),
                  error: (_, _) => WsEmptyState(
                    icon: Iconsax.warning_2,
                    title: 'app.kyb.error.title'.tr(),
                    message: 'app.kyb.error.message'.tr(),
                    actionLabel: 'app.kyb.error.retry'.tr(),
                    onAction: () => ref.invalidate(kybDossierProvider),
                  ),
                  data: _dossier,
                ),
          ),
        ]),
      ),
    );
  }

  /// Un dossier validé rend la main à l'app, sauf s'il demandait une fiche dont le rattachement est encore en cours ou a échoué.
  bool _mayLeave(KybDossier d) => d.claimEstablishmentId == null || d.claimResult == KybClaimResult.attached;

  void _leave() {
    if (_left) return;
    _left = true;
    context.router.replaceNamed('/'); // repasse par les gardes de `app`
  }

  Widget _newDossier() {
    switch (_step) {
      case _Step.choose:
        return KybChoice(onClaim: () => _go(_Step.claim), onCreate: () => _go(_Step.create));
      case _Step.claim:
        final fiche = _claim;
        if (fiche == null) {
          return KybClaimSearch(
            onPicked: (e) => setState(() => _claim = e),
            onBack: () => _go(_Step.choose),
            onCreate: () => _go(_Step.create),
          );
        }
        final claimCp = _postalCode;
        if (claimCp == null) {
          return KybRegionGate(
            initialPostalCode: fiche.postalCode,
            initialName: fiche.name,
            initialCity: fiche.city,
            onOpen: (cp) => setState(() => _postalCode = cp),
            onBack: () => setState(() => _claim = null),
          );
        }
        return KybForm(claim: fiche, postalCode: claimCp, onChangeClaim: () => setState(() {
              _claim = null;
              _postalCode = null;
            }));
      case _Step.create:
        final cp = _postalCode;
        if (cp == null) {
          return KybRegionGate(onOpen: (v) => setState(() => _postalCode = v), onBack: () => _go(_Step.choose));
        }
        return KybForm(postalCode: cp);
    }
  }

  /// Change d'étape en repartant de zéro : un code postal validé pour « créer » ne vaut pas pour « récupérer ».
  void _go(_Step step) => setState(() {
        _step = step;
        _claim = null;
        _postalCode = null;
      });

  Widget _dossier(KybDossier? dossier) {
    if (dossier == null) return _newDossier();
    switch (dossier.status) {
      case KybStatus.approved:
        final result = dossier.claimResult;
        if (dossier.claimEstablishmentId != null && result == null) {
          return _Loading(message: 'app.kyb.claim.attaching'.tr()); // le serveur rattache la fiche
        }
        if (result != null && result.failed) {
          return WsEmptyState(
            icon: WsGlyphs.closeCircle,
            title: 'app.kyb.claim.failed-title'.tr(),
            message: (result == KybClaimResult.alreadyOwned ? 'app.kyb.claim.failed-owned' : 'app.kyb.claim.failed-missing').tr(),
            actionLabel: 'app.kyb.claim.failed-action'.tr(),
            onAction: _leave,
          );
        }
        return const _Loading(); // le temps du retour à l'app
      case KybStatus.rejected:
        if (_resubmitting) return KybForm(dossier: dossier);
        final reason = dossier.rejectionReason?.trim() ?? '';
        return _Scrollable(
          WsEmptyState(
            icon: WsGlyphs.closeCircle,
            title: 'app.kyb.rejected.title'.tr(),
            message: reason.isEmpty ? 'app.kyb.rejected.default-reason'.tr() : reason,
            actionLabel: 'app.kyb.rejected.resubmit'.tr(),
            onAction: () => setState(() => _resubmitting = true),
          ),
        );
      case KybStatus.pending:
      case null: // statut illisible : le pro n'a rien à faire, comme en attente
        return _Pending(claimId: dossier.claimEstablishmentId);
    }
  }
}

enum _Step { choose, claim, create }

/// Dossier en cours d'examen ; si le pro demande une fiche, son nom est rappelé (omis tant qu'il n'est pas lu).
class _Pending extends ConsumerWidget {
  final String? claimId;
  const _Pending({this.claimId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = claimId == null ? null : ref.watch(claimedEstablishmentNameProvider(claimId!)).valueOrNull;
    final message = 'app.kyb.pending.message'.tr();
    return WsEmptyState(
      icon: WsGlyphs.clock,
      title: 'app.kyb.pending.title'.tr(),
      message: name == null ? message : '$message\n\n${'app.kyb.pending.claim'.tr(namedArgs: {'name': name})}',
    );
  }
}

/// Le motif du refus (jusqu'à 1000 caractères) peut dépasser l'écran d'un petit téléphone.
class _Scrollable extends StatelessWidget {
  final Widget child;
  const _Scrollable(this.child);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, box) => SingleChildScrollView(child: ConstrainedBox(constraints: BoxConstraints(minHeight: box.maxHeight), child: child)),
      );
}

class _Loading extends StatelessWidget {
  final String? message;
  const _Loading({this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: WsColor.primary),
          sh(12),
          Text(message ?? 'utils.loading'.tr(), style: WsText.bodySecondary, textAlign: TextAlign.center),
        ]),
      );
}

class _LogoutLink extends ConsumerWidget {
  const _LogoutLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => AccountActions.logout(context, ref),
        child: Padding(padding: EdgeInsets.symmetric(vertical: formatHeight(8)), child: Text('app.kyb.logout'.tr(), style: WsText.link)),
      );
}
