import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:wineshare_pro/controller/event_draft.dart';
import 'package:wineshare_pro/controller/event_submit.dart';
// `show` : les deux fichiers déclarent un `mediaStorageProvider` ; celui des évènements fait foi ici.
import 'package:wineshare_pro/provider/establishment_provider.dart' show isPremiumProvider, myEstablishmentProvider;
import 'package:wineshare_pro/provider/events_provider.dart';
import 'package:wineshare_pro/util/quota.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Formulaire évènement : création (p-086) ou modification (p-087), plein écran, sans barre d'onglets.
class EventFormPage extends ConsumerStatefulWidget {
  /// `null` = création.
  final EventModel? event;
  const EventFormPage({super.key, this.event});

  @override
  ConsumerState<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends ConsumerState<EventFormPage> {
  late final EventDraft _initial = EventDraft.fromEvent(widget.event);
  late EventDraft _draft = _initial;
  late final _title = TextEditingController(text: _initial.title);
  late final _description = TextEditingController(text: _initial.description);
  late final _capacity = TextEditingController(text: _initial.capacity);
  late final _onSitePrice = TextEditingController(text: _initial.onSitePrice);
  late final _registrationUrl = TextEditingController(text: _initial.registrationUrl);
  bool _saving = false;
  double? _progress; // avancement de l'envoi de l'image, affiché sur le bouton

  bool get _isEdit => widget.event != null;
  bool get _dirty => !_draft.sameAs(_initial);

  @override
  void initState() {
    super.initState();
    // p-091 : la modale « Abonnement requis » se pose SUR l'écran de création (fond assombri de la maquette).
    if (!_isEdit) WidgetsBinding.instance.addPostFrameCallback((_) => _gateQuota());
  }

  Future<void> _gateQuota() async {
    final int count;
    try {
      count = (await ref.read(myEventsProvider.future)).length;
    } catch (e, st) {
      // Lecture en échec : le formulaire reste ouvert, l'écriture échouera d'elle-même si le serveur est injoignable.
      debugPrint('quota des évènements illisible: $e\n$st');
      return;
    }
    // Lu APRÈS l'attente du réseau : laisse au SDK le temps d'annoncer l'abonnement.
    if (count < kFreeQuota || ref.read(isPremiumProvider) || !mounted) return;
    await showPremiumRequired(context, events: true);
    // Dans les deux cas (« Annuler » ou « Voir l'offre », qui ouvre p-097 par-dessus) l'écran de création se
    // ferme (formulaire vierge, le `PopScope` laisse passer).
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _capacity.dispose();
    _onSitePrice.dispose();
    _registrationUrl.dispose();
    super.dispose();
  }

  void _set(EventDraft d) => setState(() => _draft = d);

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
      await submitEvent(
        draft: _draft,
        eventId: widget.event?.id,
        establishment: est,
        repo: ref.read(eventProRepositoryProvider),
        storage: ref.read(mediaStorageProvider),
        stillMounted: () => mounted,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
    } on SubmitCancelled {
      return;
    } catch (e, st) {
      debugPrint('évènement non enregistré: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    container.invalidate(myEventsProvider);
    // `replace` : « Terminer » dépile alors directement vers la liste de l'onglet.
    if (mounted) context.router.replace(successRoute(_isEdit ? 'event-updated' : 'event-published'));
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
              title: (_isEdit ? 'app.events.form.edit-title' : 'app.events.form.create-title').tr(),
              titleStyle: WsText.feedTitle, // titre vert de p-086, style de l'en-tête de publication client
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
                      hint: 'app.events.form.title-hint'.tr(),
                      onChanged: (v) => _set(_draft.copyWith(title: v)),
                    ),
                  ),
                  proField(
                    'app.events.form.description'.tr(),
                    false,
                    proTextField(
                      controller: _description,
                      hint: 'app.events.form.description-hint'.tr(),
                      onChanged: (v) => _set(_draft.copyWith(description: v)),
                      minLines: 4,
                      maxLines: 8,
                    ),
                  ),
                  proField(
                    'app.events.form.category'.tr(),
                    true,
                    Wrap(
                      spacing: formatWidth(WsDimens.estTagGap),
                      runSpacing: formatHeight(WsDimens.estTagRunGap),
                      children: [
                        for (final c in const [EventCategory.degustation, EventCategory.atelier, EventCategory.soiree, EventCategory.salon])
                          WsChip(
                            label: 'app.events.categories.${c.name}'.tr(),
                            selected: _draft.category == c,
                            onTap: () => _set(_draft.copyWith(category: c)),
                          ),
                      ],
                    ),
                  ),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: _dateField('app.events.form.start'.tr(), _draft.startAt, errors[EventField.startAt],
                          (d) => _set(_draft.copyWith(startAt: d))),
                    ),
                    sw(12),
                    Expanded(
                      child: _dateField('app.events.form.end'.tr(), _draft.endAt, errors[EventField.endAt], (d) => _set(_draft.copyWith(endAt: d))),
                    ),
                  ]),
                  proField(
                    'app.events.form.capacity'.tr(),
                    true,
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      proTextField(
                        controller: _capacity,
                        hint: 'app.events.form.capacity-hint'.tr(),
                        onChanged: (v) => _set(_draft.copyWith(capacity: v)),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        // L'icône de p-086. Contrainte : sans elle, `prefixIcon` étire la hauteur du champ.
                        prefix: Padding(
                          padding: EdgeInsets.only(left: formatWidth(18), right: formatWidth(10)), // même retrait que l'épingle de p-093
                          child: Icon(WsGlyphs.profile2user, size: formatWidth(18), color: WsColor.textSecondary),
                        ),
                      ),
                      if (errors[EventField.capacity] case final key?)
                        ProFieldError(key.tr(namedArgs: {'count': '${_draft.registeredCount}'})),
                    ]),
                  ),
                  proField(
                    'app.events.form.paid-on-site'.tr(),
                    true,
                    Wrap(
                      spacing: formatWidth(WsDimens.estTagGap),
                      runSpacing: formatHeight(WsDimens.estTagRunGap),
                      children: [
                        for (final v in const [true, false])
                          WsChip(
                            label: (v ? 'utils.yes' : 'utils.no').tr(),
                            selected: _draft.paidOnSite == v,
                            onTap: () => _set(_draft.copyWith(paidOnSite: v)),
                          ),
                      ],
                    ),
                  ),
                  if (_draft.paidOnSite == true)
                    proField(
                      'app.events.form.on-site-price'.tr(),
                      true,
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        proTextField(
                          controller: _onSitePrice,
                          hint: 'app.events.form.on-site-price-hint'.tr(),
                          onChanged: (v) => _set(_draft.copyWith(onSitePrice: v)),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                          suffix: Padding(
                            padding: EdgeInsets.only(right: formatWidth(18)),
                            child: Text('€', style: WsText.regular(12, color: WsColor.navy)),
                          ),
                        ),
                        if (errors[EventField.onSitePrice] case final key?) ProFieldError(key.tr()),
                      ]),
                    ),
                  proField(
                    'app.events.form.registration-url'.tr(),
                    false,
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      proTextField(
                        controller: _registrationUrl,
                        hint: 'app.events.form.registration-url-hint'.tr(),
                        onChanged: (v) => _set(_draft.copyWith(registrationUrl: v)),
                        keyboardType: TextInputType.url,
                      ),
                      if (errors[EventField.registrationUrl] case final key?) ProFieldError(key.tr()),
                    ]),
                  ),
                ],
              ),
            ),
          ]),
        ),
        bottomNavigationBar: ProFormFooter(
          label: (_isEdit ? 'app.events.form.save' : 'app.events.form.publish').tr(),
          enabled: _draft.canSubmit(DateTime.now()),
          loading: _saving,
          progress: _progress,
          onTap: _submit,
        ),
      ),
    );
  }

  /// Début / Fin : date ET heure (p-086). En modification, un début déjà passé doit rester affichable :
  /// pas de borne basse à aujourd'hui.
  Widget _dateField(String label, DateTime? value, String? errorKey, ValueChanged<DateTime> onChanged) => ProDateField(
        label: label,
        hint: 'app.events.form.date-hint'.tr(),
        showTime: true,
        value: value,
        firstDate: _isEdit ? DateTime(2020) : DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 730)),
        error: errorKey?.tr(),
        onChanged: onChanged,
      );
}
