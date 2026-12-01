import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:wineshare_pro/controller/event_submit.dart' show SubmitCancelled;
import 'package:wineshare_pro/controller/wine_draft.dart';
import 'package:wineshare_pro/controller/wine_submit.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
// `show` : les deux fichiers déclarent un `mediaStorageProvider` ; celui des évènements fait foi ici.
import 'package:wineshare_pro/provider/establishment_provider.dart' show myEstablishmentProvider, wineRepositoryProvider;
import 'package:wineshare_pro/provider/events_provider.dart' show mediaStorageProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/util/wine_display.dart';
import 'package:wineshare_pro/view/widget/est_form_shells.dart' show EstDashedAddBox;
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Côté de la case photo et de sa vignette (p-082).
const double _kPhotoSide = 88;

/// Formulaire vin : ajout (p-082) ou modification, plein écran, sans barre d'onglets. La saisie est
/// illimitée : aucune modale de quota ici, la limite ne porte que sur l'affichage côté client.
class WineFormPage extends ConsumerStatefulWidget {
  /// `null` = ajout.
  final WineEntry? entry;
  const WineFormPage({super.key, this.entry});

  @override
  ConsumerState<WineFormPage> createState() => _WineFormPageState();
}

class _WineFormPageState extends ConsumerState<WineFormPage> {
  late final WineDraft _initial = WineDraft.fromEntry(widget.entry);
  late WineDraft _draft = _initial;
  late final _name = TextEditingController(text: _initial.name);
  late final _region = TextEditingController(text: _initial.region);
  late final _appellation = TextEditingController(text: _initial.appellation);
  late final _glass = TextEditingController(text: _initial.glassPrice);
  late final _bottle = TextEditingController(text: _initial.bottlePrice);
  bool _saving = false;
  double? _progress; // avancement de l'envoi de l'image, affiché sur le bouton

  bool get _isEdit => widget.entry != null;
  bool get _dirty => !_draft.sameAs(_initial);

  @override
  void initState() {
    super.initState();
    // `WsWineField` ne remonte pas sa saisie : le contrôleur est la seule source de l'intitulé.
    _name.addListener(() => _set(_draft.withName(_name.text)));
  }

  @override
  void dispose() {
    _name.dispose();
    _region.dispose();
    _appellation.dispose();
    _glass.dispose();
    _bottle.dispose();
    super.dispose();
  }

  void _set(WineDraft d) => setState(() => _draft = d);

  Future<void> _pickPhoto() async {
    final file = await pickProCover(context, title: 'app.wines.form.crop-title'.tr());
    if (file != null && mounted) _set(_draft.copyWith(newImage: file));
  }

  Future<void> _submit() async {
    final est = ref.read(myEstablishmentProvider).value;
    // `_saving` : un second tap ajouterait le vin deux fois.
    if (_saving || est == null || !_draft.canSubmit) return;
    setState(() {
      _saving = true;
      _progress = null;
    });
    try {
      await submitWine(
        draft: _draft,
        entry: widget.entry,
        establishmentId: est.id,
        repo: ref.read(wineListRepositoryProvider),
        storage: ref.read(mediaStorageProvider),
        stillMounted: () => mounted,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
    } on SubmitCancelled {
      return;
    } catch (e, st) {
      debugPrint('vin non enregistré: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    // La carte est un flux temps réel : rien à invalider.
    if (!mounted) return;
    EasyLoading.showToast((_isEdit ? 'app.wines.form.updated' : 'app.wines.form.added').tr());
    // `pop` et non `maybePop` : ce dernier repasserait par le `PopScope`.
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final est = ref.read(myEstablishmentProvider).value;
    final entry = widget.entry;
    if (_saving || est == null || entry == null || !await confirmDeleteWine(context) || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(wineListRepositoryProvider).delete(est.id, entry);
    } catch (e, st) {
      debugPrint('suppression du vin ${entry.id} impossible: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    if (!mounted) return;
    EasyLoading.showToast('app.wines.form.deleted'.tr());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final errors = _draft.errors;
    final catalog = ref.watch(wineCatalogProvider).valueOrNull ?? const <WineModel>[];
    final estId = ref.watch(myEstablishmentProvider).valueOrNull?.id;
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
              title: (_isEdit ? 'app.wines.form.edit-title' : 'app.wines.form.add-title').tr(),
              titleStyle: WsText.feedTitle, // titre vert de p-082, comme les formulaires évènement
              // `maybePop` passe par le `PopScope` (auto_route 5 n'a pas de `router.maybePop`).
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(24)),
                children: [
                  proField(
                    'app.wines.form.name'.tr(),
                    true,
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      WsWineField(
                        controller: _name,
                        hint: 'app.wines.form.name-hint'.tr(),
                        // Catalogue encore en chargement : aucune suggestion, la saisie libre reste possible.
                        suggestionsOf: (p) => ref.read(wineRepositoryProvider).suggest(catalog, p, establishmentId: estId),
                        onPicked: (w) {
                          _set(_draft.linkTo(w));
                          _name.text = w.name;
                          // Suggestion : le brouillon remplit région et appellation d'un coup, les champs suivent.
                          _region.text = _draft.region;
                          _appellation.text = _draft.appellation;
                        },
                      ),
                      sh(6),
                      Text('app.wines.form.suggestions-caption'.tr(), style: WsText.formSubtitle),
                    ]),
                  ),
                  _prices(errors),
                  proField(
                    'app.wines.form.region'.tr(),
                    true,
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      proTextField(controller: _region, hint: 'app.wines.form.region-hint'.tr(), onChanged: (v) => _set(_draft.copyWith(region: v))),
                      sh(8),
                      _countries(),
                    ]),
                  ),
                  proField(
                    'app.wines.form.appellation'.tr(),
                    false,
                    proTextField(controller: _appellation, hint: 'app.wines.form.appellation-hint'.tr(), onChanged: (v) => _set(_draft.copyWith(appellation: v))),
                  ),
                  proField('app.wines.form.photo'.tr(), false, _photo()),
                  if (_isEdit)
                    Center(
                      child: TextButton(
                        onPressed: _saving ? null : _delete,
                        child: Text('app.wines.form.delete'.tr(), style: WsText.medium(14, color: WsColor.danger)), // aucune maquette
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),
        bottomNavigationBar: ProFormFooter(
          label: 'app.wines.form.save'.tr(),
          enabled: _draft.canSubmit,
          loading: _saving,
          progress: _progress,
          onTap: _submit,
        ),
      ),
    );
  }

  /// Prix au verre | Prix bouteille (p-082), au moins un des deux : son message passe sous la rangée.
  Widget _prices(Map<WineField, String> errors) => Padding(
        padding: EdgeInsets.only(bottom: formatHeight(WsDimens.estSectionGap)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Indices « 12 », « 60 » : les chiffres de p-082, rien à traduire.
            Expanded(child: _price('app.wines.form.glass-price'.tr(), _glass, '12', errors[WineField.glassPrice], (v) => _draft.copyWith(glassPrice: v))),
            sw(12),
            Expanded(child: _price('app.wines.form.bottle-price'.tr(), _bottle, '60', errors[WineField.bottlePrice], (v) => _draft.copyWith(bottlePrice: v))),
          ]),
          sh(6),
          Text('app.wines.form.prices-help'.tr(), style: WsText.formSubtitle),
          if (errors[WineField.prices] case final key?) ProFieldError(key.tr()),
        ]),
      );

  /// Champ « € » de la promotion (p-090). Toute saisie marque les prix comme touchés : les vider tous
  /// les deux fait alors apparaître « Indiquez au moins un prix ».
  Widget _price(String label, TextEditingController controller, String hint, String? error, WineDraft Function(String) update) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        WsFieldLabel(text: label, required: false),
        proTextField(
          controller: controller,
          hint: hint,
          onChanged: (v) => _set(update(v).copyWith(pricesTouched: true)),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          suffix: Padding(
            padding: EdgeInsets.only(right: formatWidth(18)), // même retrait que le texte du champ
            child: Text('€', style: WsText.regular(12, color: WsColor.navy)), // « € » de p-082
          ),
        ),
        if (error != null) ProFieldError(error.tr()),
      ]);

  /// Pays de la région. Une rangée défilante et non un `Wrap` : 14 pays sur cinq rangées, plus le clavier
  /// ouvert sur la région, dépasseraient la hauteur d'écran.
  Widget _countries() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (i, (code, name)) in kWineCountries.indexed) ...[
            if (i > 0) sw(WsDimens.estTagGap),
            WsChip(label: '${flagOf(code)} $name'.trim(), selected: _draft.country == code, onTap: () => _set(_draft.copyWith(country: code))),
          ],
        ]),
      );

  /// Case « + » pointillée (p-082), puis la vignette : un tap la remplace, la croix la retire.
  Widget _photo() {
    final file = _draft.newImage;
    final url = _draft.imageUrl;
    if (file == null && url == null) return Align(alignment: Alignment.centerLeft, child: EstDashedAddBox(side: _kPhotoSide, onTap: _pickPhoto));
    final side = formatWidth(_kPhotoSide);
    return Align(
      alignment: Alignment.centerLeft,
      child: Stack(clipBehavior: Clip.none, children: [
        GestureDetector(
          onTap: _pickPhoto,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
            child: file != null
                ? Image.file(file, width: side, height: side, fit: BoxFit.cover)
                : CachedNetworkImage(imageUrl: url!, width: side, height: side, fit: BoxFit.cover, errorWidget: (_, _, _) => const ColoredBox(color: WsColor.surfaceMuted)),
          ),
        ),
        // Même croix que les photos de la fiche (`_Removable` de establishment_form.dart).
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _set(_draft.withoutImage()),
            child: Padding(
              padding: EdgeInsets.all(formatWidth(4)), // cible tactile de la croix
              child: Container(
                padding: EdgeInsets.all(formatWidth(2)),
                decoration: const BoxDecoration(color: WsColor.overlay, shape: BoxShape.circle),
                child: Icon(WsGlyphs.close, size: formatWidth(14), color: WsColor.white), // taille de la croix
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
