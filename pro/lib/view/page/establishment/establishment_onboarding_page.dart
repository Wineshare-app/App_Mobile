import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/messages_provider.dart' show userRepositoryProvider;
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/widget/establishment_sections.dart';

/// Uid du compte connecté. Surchargé par les tests : `FirebaseAuth` n'y est pas initialisé.
final currentUidProvider = Provider<String?>((_) => FirebaseAuth.instance.currentUser?.uid);

/// Inscription du pro, étape « Mon établissement » : p-104 (informations générales) puis p-105 (horaires d'ouverture),
/// avec « Continuer » en bas (pas de « Passer » : les champs sont obligatoires). Route `profil-completion` : le squelette y envoie tout compte dont
/// `profilCompleted` n'est pas vrai (`requireProfilCompletion`), une fois la garde KYB passée — avant l'approbation du
/// dossier, les règles interdisent d'écrire la fiche.
///
/// Même formulaire et mêmes sous-onglets que l'onglet Établissement (`EstablishmentSections`), donc même brouillon :
/// rien n'est écrit avant le « Continuer » de la seconde étape, qui crée la fiche en une écriture.
class EstablishmentOnboardingPage extends ConsumerStatefulWidget {
  /// Appelée quand l'étape est terminée. `null` : ouvre l'app. Sert aux tests, qui n'ont pas de routeur.
  final VoidCallback? onFinished;

  const EstablishmentOnboardingPage({super.key, this.onFinished});

  @override
  ConsumerState<EstablishmentOnboardingPage> createState() => _EstablishmentOnboardingPageState();
}

class _EstablishmentOnboardingPageState extends ConsumerState<EstablishmentOnboardingPage> {
  /// Même durée que l'onglet : la phrase « adresse non localisée » est longue.
  static const _geocodeToastDuration = Duration(seconds: 5);

  /// 0 = informations générales, 1 = horaires et visibilité.
  int _tab = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    // Un pro qui a déjà une fiche (compte antérieur à cette étape, ou fiche créée ailleurs) n'a rien à remplir : on le laisse passer.
    ref.listenManual(myEstablishmentProvider, (_, next) {
      if (next.valueOrNull != null) _finish();
    }, fireImmediately: true);
  }

  EstablishmentFormController get _form => ref.read(establishmentFormControllerProvider.notifier);

  /// Marque le profil complété (le squelette ne redirige plus ici), puis ouvre l'app.
  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final uid = ref.read(currentUidProvider);
    try {
      if (uid != null) await ref.read(userRepositoryProvider).markProfilCompleted(uid);
    } catch (_) {
      _finishing = false;
      if (mounted) EasyLoading.showError('utils.error-default'.tr());
      return;
    }
    if (!mounted) return;
    // Ne laisse pas une saisie dans l'onglet Établissement.
    _form.reset();
    final done = widget.onFinished;
    if (done != null) {
      done();
    } else {
      context.router.replaceAll([const LoggedUserAppCoreRoute(children: [ProShellRoute()])]);
    }
  }

  Future<void> _continue() async {
    if (_tab == 0) {
      setState(() => _tab = 1);
      return;
    }
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final ok = await _form.save(ownerUid: uid);
    if (!mounted) return;
    if (!ok) {
      EasyLoading.showError('utils.error-default'.tr());
      return;
    }
    // La fiche est enregistrée dans les deux cas ; l'adresse non localisée se dit sans bloquer.
    if (ref.read(establishmentFormControllerProvider).addressNotLocated) {
      EasyLoading.showToast('app.establishment.save.geocode-failed'.tr(), duration: _geocodeToastDuration);
    }
    // Le fournisseur a gardé le `null` lu avant la création : sans relecture, l'onglet Évènements & promos dirait « Complétez d'abord votre fiche ».
    // `_finish` pose `_finishing` avant que la relecture ne rappelle l'écouteur : pas de boucle.
    ref.invalidate(myEstablishmentProvider);
    await _finish();
  }

  @override
  Widget build(BuildContext context) {
    final fiche = ref.watch(myEstablishmentProvider);
    final form = ref.watch(establishmentFormControllerProvider);
    final canContinue = form.isValid(premium: ref.watch(isPremiumProvider)) && form.contactValid && !form.saving && !_finishing;
    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(
            title: 'app.establishment.title'.tr(),
            titleStyle: WsText.feedTitle,
            centerTitle: false,
            // Le Figma dessine la flèche sur les deux étapes ; sur la première il n'y a nulle part où revenir.
            showBack: _tab > 0,
            onBack: () => setState(() => _tab = 0),
          ),
          sh(12),
          Expanded(
            child: fiche.when(
              loading: () => const Center(child: CircularProgressIndicator(color: WsColor.primary)),
              error: (_, _) => WsEmptyState(
                icon: Iconsax.warning_2,
                title: 'app.establishment.error.title'.tr(),
                message: 'app.establishment.error.message'.tr(),
                actionLabel: 'app.establishment.error.retry'.tr(),
                onAction: () => ref.invalidate(myEstablishmentProvider),
              ),
              // Une fiche existante : `_finish` est déjà parti, on ne montre pas un formulaire à demi rempli.
              data: (e) => e != null
                  ? const Center(child: CircularProgressIndicator(color: WsColor.primary))
                  : EstablishmentSections(e: null, tab: _tab, onTab: (i) => setState(() => _tab = i)),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(14)),
            child: Button(
              text: 'utils.continue'.tr(),
              themeName: UiThemeKeys.buttonPrimary,
              enabled: canContinue,
              isLoading: form.saving,
              onTap: canContinue ? _continue : null,
              height: formatHeight(WsDimens.publishButtonHeight),
              width: double.infinity,
              decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
              buttonTextStyle: WsText.publishButton,
            ),
          ),
        ]),
      ),
    );
  }
}
