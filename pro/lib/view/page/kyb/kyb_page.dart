import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/util/account_actions.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_form.dart';

/// Vérification KYB (route racine `kyb`, sans garde : la `KybGuard` de `app` y envoie tant que le dossier n'est pas
/// `APPROVED`). Suit `kybDossierProvider` : formulaire (aucun dossier), attente (`PENDING`), refus et nouvelle
/// soumission (`REJECTED`), retour à l'app (`APPROVED`). « Se déconnecter » est toujours là : sans lui, un pro en
/// attente serait enfermé.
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

  @override
  Widget build(BuildContext context) {
    ref.listen(kybDossierProvider, (_, next) {
      // Pas pendant un rechargement : Riverpod y garde la valeur précédente, qui pourrait être celle d'un autre compte.
      if (next.isLoading) return;
      final status = next.valueOrNull?.status;
      if (status == KybStatus.approved && !_left) {
        _left = true;
        context.router.replaceNamed('/'); // repasse par les gardes de `app`
      }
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

  Widget _dossier(KybDossier? dossier) {
    if (dossier == null) return const KybForm();
    switch (dossier.status) {
      case KybStatus.approved:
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
        return WsEmptyState(icon: WsGlyphs.clock, title: 'app.kyb.pending.title'.tr(), message: 'app.kyb.pending.message'.tr());
    }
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
  const _Loading();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: WsColor.primary),
          sh(12),
          Text('utils.loading'.tr(), style: WsText.bodySecondary),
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
