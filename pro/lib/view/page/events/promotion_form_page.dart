import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:wineshare_pro/controller/event_submit.dart' show SubmitCancelled;
import 'package:wineshare_pro/controller/promo_draft.dart';
import 'package:wineshare_pro/controller/promo_submit.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
// `show` : les deux fichiers déclarent un `mediaStorageProvider` ; celui des évènements fait foi ici.
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider, myEstablishmentProvider;
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/util/quota.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Formulaire promotion : création (p-089 / p-090) ou modification (p-108), plein écran, sans barre
/// d'onglets. Même squelette que `EventFormPage`.
class PromotionFormPage extends ConsumerStatefulWidget {
  /// `null` = création.
  final ProPromotion? promotion;
  const PromotionFormPage({super.key, this.promotion});

  @override
  ConsumerState<PromotionFormPage> createState() => _PromotionFormPageState();
}

class _PromotionFormPageState extends ConsumerState<PromotionFormPage> {
  late final PromoDraft _initial = PromoDraft.fromPromotion(widget.promotion, today: DateTime.now());
  late PromoDraft _draft = _initial;
  late final _title = TextEditingController(text: _initial.title);
  late final _description = TextEditingController(text: _initial.description);
  late final _value = TextEditingController(text: _initial.value);
  late final _minPurchase = TextEditingController(text: _initial.minPurchase);
  bool _saving = false;
  double? _progress; // avancement de l'envoi de l'image, affiché sur le bouton

  bool get _isEdit => widget.promotion != null;
  bool get _dirty => !_draft.sameAs(_initial);

  @override
  void initState() {
    super.initState();
    // p-092 : la modale « Abonnement requis » se pose SUR l'écran de création.
    if (!_isEdit) WidgetsBinding.instance.addPostFrameCallback((_) => _gateQuota());
  }

  Future<void> _gateQuota() async {
    final int count;
    try {
      count = (await ref.read(myPromotionsProvider.future)).length;
    } catch (e, st) {
      // Lecture en échec : le formulaire reste ouvert, l'écriture échouera d'elle-même si le serveur est injoignable.
      debugPrint('quota des promotions illisible: $e\n$st');
      return;
    }
    // Lu APRÈS l'attente du réseau : laisse au SDK le temps d'annoncer l'abonnement.
    if (count < kFreeQuota || ref.read(isPremiumProvider) || !mounted) return;
    await showPremiumRequired(context, events: false);
    // Dans les deux cas (« Annuler » ou « Voir l'offre », qui ouvre p-097 par-dessus) l'écran de création se
    // ferme (formulaire vierge, le `PopScope` laisse passer).
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _value.dispose();
    _minPurchase.dispose();
    super.dispose();
  }

  void _set(PromoDraft d) => setState(() => _draft = d);

  Future<void> _pickCover() async {
    final file = await pickProCover(context, title: 'app.events.form.crop-title'.tr());
    if (file != null && mounted) _set(_draft.copyWith(newImage: file));
  }

  Future<void> _submit() async {
    final est = ref.read(myEstablishmentProvider).value;
    // `_saving` : un second tap créerait un doublon, et dépasserait le quota.
    if (_saving || est == null || !_draft.canSubmit(DateTime.now())) return;
    // Capturé avant l'envoi : l'écran peut être quitté pendant l'écriture (`ref` est alors inutilisable),
    // la liste de l'onglet doit quand même se rafraîchir.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _progress = null;
    });
    try {
      await submitPromotion(
        draft: _draft,
        promotionId: widget.promotion?.id,
        establishment: est,
        repo: ref.read(promotionProRepositoryProvider),
        storage: ref.read(mediaStorageProvider),
        stillMounted: () => mounted,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
    } on SubmitCancelled {
      return;
    } catch (e, st) {
      debugPrint('promotion non enregistrée: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    container.invalidate(myPromotionsProvider);
    // `replace` : « Terminer » dépile alors directement vers la liste de l'onglet.
    if (mounted) context.router.replace(successRoute(_isEdit ? 'promotion-updated' : 'promotion-published'));
  }

  @override
  Widget build(BuildContext context) {
    final errors = _draft.errors(DateTime.now());
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!await confirmLeaveForm(context) || !context.mounted) return;
        // `Navigator.pop` et non `maybePop` : ce dernier repasserait par ce `PopScope`.
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(
              title: (_isEdit ? 'app.events.promo-form.edit-title' : 'app.events.promo-form.create-title').tr(),
              titleStyle: WsText.feedTitle, // même titre vert que p-086
              // `maybePop` passe par le `PopScope` (auto_route 5 n'a pas de `router.maybePop`).
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(24)),
                children: [
                  ProCoverPicker(file: _draft.newImage, url: _draft.imageUrl, onTap: _pickCover),
                  sh(WsDimens.estSectionGap),
                  proField(
                    'app.events.form.title'.tr(),
                    true,
                    proTextField(
                      controller: _title,
                      hint: 'app.events.promo-form.title-hint'.tr(),
                      onChanged: (v) => _set(_draft.copyWith(title: v)),
                    ),
                  ),
                  proField(
                    'app.events.promo-form.type'.tr(),
                    true,
                    Wrap(
                      spacing: formatWidth(WsDimens.estTagGap),
                      runSpacing: formatHeight(WsDimens.estTagRunGap),
                      children: [
                        for (final t in const [PromoDiscountType.percent, PromoDiscountType.amount, PromoDiscountType.twoPlusOne])
                          WsChip(
                            label: 'app.events.promo-form.types.${t.name}'.tr(),
                            selected: _draft.type == t,
                            onTap: () => _set(_draft.copyWith(type: t)),
                          ),
                      ],
                    ),
                  ),
                  ..._grid(errors),
                  proField(
                    'app.events.form.description'.tr(),
                    false,
                    proTextField(
                      controller: _description,
                      hint: 'app.events.promo-form.description-hint'.tr(),
                      onChanged: (v) => _set(_draft.copyWith(description: v)),
                      minLines: 4,
                      maxLines: 8,
                    ),
                  ),
                ],
              ),
            ),
          ]),
        ),
        bottomNavigationBar: ProFormFooter(
          label: (_isEdit ? 'app.events.promo-form.save' : 'app.events.promo-form.publish').tr(),
          enabled: _draft.canSubmit(DateTime.now()),
          loading: _saving,
          progress: _progress,
          onTap: _submit,
        ),
      ),
    );
  }

  /// Grille recomposée selon le type (p-089 / p-090), puis Début | Fin toujours sur leur ligne (décision du
  /// contrôleur ; le Début, décision du 22/09, n'est sur aucune maquette). Pourcentage : Valeur seule ;
  /// montant fixe : Valeur | seuil ; 2 + 1 offert : rien. Les clés empêchent un champ qui change de place
  /// d'hériter de l'état de son voisin (un `FormDateField` garde sa date). Les saisies masquées restent dans
  /// leurs contrôleurs.
  List<Widget> _grid(Map<PromoField, String> errors) {
    final unit = _draft.type == PromoDiscountType.percent ? '%' : '€';
    return [
      if (_draft.hasValue)
        _pair(
          KeyedSubtree(
            key: const ValueKey('value'),
            // Indices « 30 », « 10 », « 25 » : les chiffres de p-089 / p-090, rien à traduire.
            child: _numberField('app.events.promo-form.value'.tr(), true, _value, unit == '%' ? '30' : '10', unit, errors[PromoField.value],
                (v) => _set(_draft.copyWith(value: v))),
          ),
          _draft.hasMinPurchase
              ? KeyedSubtree(
                  key: const ValueKey('minPurchase'),
                  child: _numberField('app.events.promo-form.min-purchase'.tr(), false, _minPurchase, '25', '€', errors[PromoField.minPurchase],
                      (v) => _set(_draft.copyWith(minPurchase: v))),
                )
              : const SizedBox(),
        ),
      _pair(
        _dateField(const ValueKey('startAt'), 'app.events.promo-form.start'.tr(), _draft.startAt, null, (d) => _set(_draft.copyWith(startAt: d))),
        _dateField(const ValueKey('validUntil'), 'app.events.promo-form.end'.tr(), _draft.validUntil, errors[PromoField.validUntil],
            (d) => _set(_draft.copyWith(validUntil: d))),
      ),
    ];
  }

  /// Deux colonnes égales : une valeur seule garde la demi-largeur de p-089.
  Widget _pair(Widget left, Widget right) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: left),
        sw(12),
        Expanded(child: right),
      ]);

  Widget _numberField(String label, bool required, TextEditingController controller, String hint, String unit, String? error,
          ValueChanged<String> onChanged) =>
      proField(
        label,
        required,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          proTextField(
            controller: controller,
            hint: hint,
            onChanged: onChanged,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            suffix: Padding(
              padding: EdgeInsets.only(right: formatWidth(18)), // même retrait que le texte du champ
              child: Text(unit, style: WsText.regular(12, color: WsColor.navy)), // « % » de p-089
            ),
          ),
          if (error != null) ProFieldError(error.tr()),
        ]),
      );

  /// Début / Fin : jours civils, sans heure — `PromoDraft` les étend à la journée entière.
  /// En modification, des dates déjà passées doivent rester affichables : pas de borne basse à aujourd'hui.
  Widget _dateField(Key key, String label, DateTime? value, String? errorKey, ValueChanged<DateTime> onChanged) => ProDateField(
        key: key,
        label: label,
        hint: 'app.events.promo-form.date-hint'.tr(),
        showTime: false,
        value: value,
        firstDate: _isEdit ? DateTime(2020) : DateUtils.dateOnly(DateTime.now()),
        lastDate: DateTime.now().add(const Duration(days: 730)),
        error: errorKey?.tr(),
        onChanged: onChanged,
      );
}
