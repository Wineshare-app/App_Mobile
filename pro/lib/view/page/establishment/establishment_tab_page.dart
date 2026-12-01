import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/widget/establishment_form.dart';
import 'package:wineshare_pro/view/widget/establishment_sections.dart';
import 'package:wineshare_pro/view/widget/notification_bell.dart';

/// Onglet « Établissement » du shell — **hôte** du formulaire (p-093 / p-094).
///
/// Il fournit ce que `EstablishmentForm` n'a pas le droit d'avoir pour rester remontable sous
/// le chrome de l'onboarding : l'en-tête, la barre « Enregistrer » collante et la modale de
/// sortie p-095. L'icône « œil » ouvre l'aperçu p-096 ; celle des statistiques ouvre p-109,
/// empilée dans l'onglet.

class EstablishmentTabPage extends ConsumerStatefulWidget {
  const EstablishmentTabPage({super.key});

  @override
  ConsumerState<EstablishmentTabPage> createState() => _EstablishmentTabPageState();
}

class _EstablishmentTabPageState extends ConsumerState<EstablishmentTabPage> {
  /// Plus long que le toast par défaut : la phrase « adresse non localisée » est longue.
  static const _geocodeToastDuration = Duration(seconds: 5);

  int _tab = 0;

  /// Onglet initial du shell : passe à chaque connexion. Un compte dont la fiche a un logo mais aucune photo
  /// de profil la récupère ici. Jamais bloquant : erreur journalisée, l'onglet reste utilisable.
  @override
  void initState() {
    super.initState();
    ref.listenManual(myEstablishmentProvider, (_, next) {
      final est = next.valueOrNull; // `.value` relance l'erreur d'un AsyncError (Riverpod 2.6)
      if (est == null) return;
      ref.read(profileImageBackfillProvider)(est).catchError((e) => debugPrint('rattrapage de la photo de profil impossible: $e'));
    }, fireImmediately: true);
  }

  /// Une sortie réelle : retour système, ou changement d'onglet du shell.
  /// Le changement de SOUS-onglet n'en est pas une, l'état vit dans le contrôleur.
  Future<bool> _confirmLeave() => confirmLeaveEstablishmentForm(context, ref);

  /// L'icône « œil » NAVIGUE désormais : la garde p-095 revient sur elle seule, sinon ouvrir
  /// l'aperçu avec des modifications en cours les perdrait. « Continuer » abandonne la saisie
  /// (`confirmLeaveEstablishmentForm` remet le contrôleur à ses valeurs chargées) puis ouvre
  /// l'aperçu, qui montre donc bien ce qui est en base.
  Future<void> _openPreview() async {
    if (!await _confirmLeave() || !mounted) return;
    await context.router.push(const EstablishmentPreviewRoute());
  }

  /// Statistiques (p-109) : empilées dans l'onglet, sans garde p-095 — le formulaire reste monté
  /// dessous, rien de la saisie n'est perdu.
  void _openStats() => context.router.push(const EstablishmentStatsRoute());

  Future<void> _save() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final ok = await ref.read(establishmentFormControllerProvider.notifier).save(ownerUid: uid);
    if (!mounted) return;
    if (!ok) {
      EasyLoading.showError('utils.error-default'.tr());
      return;
    }
    // Un seul toast à la fois : la fiche est enregistrée dans les deux cas, mais l'adresse non localisée se dit
    // (sans bloquer) plutôt que d'être noyée sous « Fiche enregistrée ».
    if (ref.read(establishmentFormControllerProvider).addressNotLocated) {
      EasyLoading.showToast('app.establishment.save.geocode-failed'.tr(), duration: _geocodeToastDuration);
    } else {
      EasyLoading.showSuccess('app.establishment.save.done'.tr());
    }
    // Relit la fiche : c'est la seule preuve que l'écriture a bien pris côté serveur.
    ref.invalidate(myEstablishmentProvider);
  }

  @override
  Widget build(BuildContext context) {
    final fiche = ref.watch(myEstablishmentProvider);
    final form = ref.watch(establishmentFormControllerProvider);
    final premium = ref.watch(isPremiumProvider);
    return PopScope(
      canPop: !form.dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!await _confirmLeave() || !context.mounted) return;
        // `pop()` et non `maybePop()` : ce dernier repasserait par ce `PopScope`. Et la pile de
        // l'onglet peut être vide (le formulaire en est la racine) — la saisie est déjà rendue
        // à ses valeurs chargées par la modale, il n'y a plus rien à protéger.
        final navigator = Navigator.of(context);
        if (navigator.canPop()) navigator.pop();
      },
      child: SafeArea(
        child: Column(children: [
          sh(12),
          _Header(onStats: _openStats, onPreview: _openPreview),
          sh(12),
          Expanded(
            child: fiche.when(
              loading: () => Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(color: WsColor.primary),
                  sh(12),
                  Text('utils.loading'.tr(), style: WsText.bodySecondary),
                ]),
              ),
              error: (_, _) => WsEmptyState(
                icon: Iconsax.warning_2,
                title: 'app.establishment.error.title'.tr(),
                message: 'app.establishment.error.message'.tr(),
                actionLabel: 'app.establishment.error.retry'.tr(),
                onAction: () => ref.invalidate(myEstablishmentProvider),
              ),
              // `null` = aucune fiche : l'état d'un pro qui vient de s'inscrire, pas une erreur.
              // Le formulaire est le même, il crée le document au premier enregistrement.
              data: (e) => EstablishmentSections(e: e, tab: _tab, onTab: (i) => setState(() => _tab = i)),
            ),
          ),
          // Décision user : une écriture Firestore par session d'édition, donc la barre
          // n'existe QUE quand le formulaire est modifié. Rien n'est dessiné sur p-093.
          if (form.dirty) _SaveBar(state: form, premium: premium, onSave: _save),
        ]),
      ),
    );
  }
}

/// En-tête maison : titre à gauche + statistiques, aperçu et notifications à droite, sur une seule ligne.
/// `WsPageHeader` ne convient pas (titre centré, une seule action large de 24).
class _Header extends StatelessWidget {
  final VoidCallback onStats, onPreview;
  const _Header({required this.onStats, required this.onPreview});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
        child: Row(children: [
          Expanded(child: Text('app.establishment.title'.tr(), style: WsText.feedTitle)),
          // Histogramme → Statistiques p-109, œil → aperçu p-096.
          // Gouttière = padding par défaut d'`IconButton` ; aucune valeur n'est mesurable sur p-093.
          _headerIcon(WsGlyphs.chart, onStats),
          _headerIcon(WsGlyphs.eye, onPreview),
          // Cloche des notifications : même emplacement tactile que les `IconButton` voisins.
          const SizedBox.square(dimension: kMinInteractiveDimension, child: Center(child: NotificationBell())),
        ]),
      );

  Widget _headerIcon(IconData icon, VoidCallback onPressed) => IconButton(
        icon: Icon(icon, size: formatWidth(WsDimens.proHeaderIcon), color: WsColor.primaryFeed),
        onPressed: onPressed,
      );
}

/// Barre collante, au-dessus de la barre d'onglets du shell (l'onglet est le `body` du shell,
/// son bas touche donc la tab bar). Mise en forme reprise du pied de la publication client.
class _SaveBar extends StatelessWidget {
  final EstablishmentFormState state;
  final bool premium;
  final VoidCallback onSave;
  const _SaveBar({required this.state, required this.premium, required this.onSave});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(14), formatWidth(WsDimens.hPadding), formatHeight(14)), // aucune barre n'est dessinée
        decoration: const BoxDecoration(color: WsColor.white, boxShadow: [BoxShadow(color: WsColor.bottomBarShadow, offset: Offset(0, -4), blurRadius: 12)]),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Un brouillon incomplet reste enregistrable (l'onboarding p-105 propose « Passer »),
          // mais il ne peut pas rester publié : on le dit au lieu de le subir.
          if (!state.isValid(premium: premium)) ...[
            Text('app.establishment.save.incomplete'.tr(), style: WsText.formSubtitle, textAlign: TextAlign.center),
            sh(8),
          ],
          Button(
            text: 'utils.save'.tr(),
            themeName: UiThemeKeys.buttonPrimary,
            enabled: state.contactValid,
            isLoading: state.saving,
            onTap: state.contactValid ? onSave : null,
            height: formatHeight(WsDimens.publishButtonHeight),
            width: double.infinity,
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            buttonTextStyle: WsText.publishButton,
          ),
        ]),
      );
}
