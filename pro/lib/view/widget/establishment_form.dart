import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/repository/address_suggester.dart';
import 'package:wineshare_pro/view/widget/est_form_shells.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart' show ProFieldError;
import 'package:wineshare_pro/view/widget/quota_banner.dart';
import 'package:wineshare_pro/view/widget/tags_sheet.dart';

/// Onglet « Informations générales » de la fiche (p-093).
///
/// **Sans Scaffold, sans en-tête et sans pied** : l'onboarding p-104/105 le remontera tel quel
/// sous un autre chrome. L'hôte fournit l'en-tête, la barre « Enregistrer » et la modale de
/// sortie ; ce widget ne fait que saisir.
class EstablishmentForm extends ConsumerStatefulWidget {
  /// `null` = fiche pas encore créée.
  final EstablishmentModel? establishment;
  const EstablishmentForm({super.key, this.establishment});

  @override
  ConsumerState<EstablishmentForm> createState() => _EstablishmentFormState();
}

/// Pause après la dernière frappe avant de demander des suggestions d'adresse.
const _suggestDelay = Duration(milliseconds: 300);

class _EstablishmentFormState extends ConsumerState<EstablishmentForm> {
  late final TextEditingController _name, _description, _address, _contactEmail, _contactPhone;

  /// Suggestions d'adresse sous le champ. Purement visuelles : seul le choix d'une suggestion touche le contrôleur.
  final FocusNode _addressFocus = FocusNode();
  final GlobalKey _addressKey = GlobalKey();
  List<AddressSuggestion> _suggestions = const [];
  Timer? _suggestTimer;

  /// Incrémenté à chaque frappe, choix ou perte de focus : la réponse d'une requête dont le numéro n'est plus le courant est
  /// ignorée (une réponse lente ne doit pas écraser celle de la dernière frappe).
  int _suggestSeq = 0;

  /// Valeurs de départ, calculées SANS toucher au provider : Riverpod interdit de le modifier
  /// pendant un cycle de vie de widget. `hydrate` les repose ensuite, et il est idempotent —
  /// au retour du sous-onglet « Horaires » c'est la saisie en cours qui fait foi.
  late final EstablishmentFormState _seed;

  EstablishmentFormController get _c => ref.read(establishmentFormControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final current = ref.read(establishmentFormControllerProvider);
    _seed = current.hydrated ? current : EstablishmentFormState.from(widget.establishment);
    Future.microtask(() => _c.hydrate(widget.establishment));
    _name = TextEditingController(text: _seed.name);
    _description = TextEditingController(text: _seed.description);
    _address = TextEditingController(text: _seed.address);
    _contactEmail = TextEditingController(text: _seed.contactEmail);
    _contactPhone = TextEditingController(text: _seed.contactPhone);
    _addressFocus.addListener(() {
      if (!_addressFocus.hasFocus) _clearSuggestions();
    });
  }

  @override
  void dispose() {
    _suggestTimer?.cancel();
    _addressFocus.dispose();
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _contactEmail.dispose();
    _contactPhone.dispose();
    super.dispose();
  }

  /// Chaque frappe est écrite dans le brouillon ; les suggestions suivent après [_suggestDelay], à partir de
  /// [kSuggestMinChars] caractères. Une panne de la source ne se voit pas : la liste reste vide, la saisie libre.
  void _onAddressChanged(String text) {
    _c.setAddress(text);
    _suggestTimer?.cancel();
    final seq = ++_suggestSeq;
    if (text.trim().length < kSuggestMinChars) {
      _clearSuggestions();
      return;
    }
    _suggestTimer = Timer(_suggestDelay, () async {
      final found = await ref.read(addressSuggesterProvider).suggest(text);
      if (!mounted || seq != _suggestSeq) return;
      setState(() => _suggestions = found);
      if (found.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _revealAddress());
    });
  }

  /// Cale le champ en haut de la zone visible : clavier ouvert et barre « Enregistrer » posée, il ne reste sinon qu'une
  /// ligne ou deux de la liste à l'écran.
  void _revealAddress() {
    final target = _addressKey.currentContext;
    if (mounted && target != null) Scrollable.ensureVisible(target, alignment: 0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }

  void _clearSuggestions() {
    _suggestTimer?.cancel();
    _suggestSeq++;
    if (mounted && _suggestions.isNotEmpty) setState(() => _suggestions = const []);
  }

  /// Le libellé complet devient l'adresse ; la position, la commune, le code postal et la région de la suggestion partent à
  /// l'enregistrement sans géocodage. Le clavier se ferme : l'adresse est saisie.
  void _pickSuggestion(AddressSuggestion s) {
    _clearSuggestions();
    _address.value = TextEditingValue(text: s.label, selection: TextSelection.collapsed(offset: s.label.length));
    _c.selectSuggestion(s);
    _addressFocus.unfocus();
  }

  Future<void> _pickTags(List<String> current) async {
    final picked = await showEstTagsSheet(context, selected: current);
    if (picked != null) _c.setTags(picked);
  }

  /// Motif exact de la brique publication du client : `image_picker` puis, pour le logo,
  /// `WsImageCropper` de commun. Les photos partent sans recadrage — le cropper de commun est
  /// figé en 1:1 et son paramètre `aspectRatio` n'existe pas encore.
  Future<void> _pickPhoto() async {
    // Galerie pleine pour un compte gratuit : la modale « Abonnement requis » remplace le sélecteur d'images.
    if (!_c.canAddPhoto) return showPremiumRequired(context, messageKey: 'app.events.premium.photos');
    final file = await _pickFile();
    if (file != null) _c.addPhoto(file);
  }

  Future<void> _pickLogo() async {
    final file = await _pickFile();
    if (file == null || !mounted) return;
    final cropped = await Navigator.of(context).push<File>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => WsImageCropper(
        source: file,
        title: 'app.establishment.crop.title'.tr(),
        cropLabel: 'app.establishment.crop.crop'.tr(),
        rotateLabel: 'app.establishment.crop.rotate'.tr(),
        onClose: () => Navigator.of(ctx).pop(),
        onDone: (f) => Navigator.of(ctx).pop(f),
      ),
    ));
    if (cropped != null && mounted) _c.setLogo(cropped);
  }

  Future<File?> _pickFile() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery);
      return x == null ? null : File(x.path);
    } catch (_) {
      EasyLoading.showError('app.establishment.photos-error'.tr());
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final watched = ref.watch(establishmentFormControllerProvider);
    // Une frame sépare la construction du premier `hydrate` : sans ce repli, les tags et les
    // photos de la fiche clignoteraient vides à l'ouverture.
    final s = watched.hydrated ? watched : _seed;
    final premium = ref.watch(isPremiumProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _field(
        'app.establishment.type'.tr(),
        true,
        EstSegmented(
          labels: ['app.establishment.types.bar'.tr(), 'app.establishment.types.caviste'.tr()],
          activeIndex: s.typeIndex,
          onChanged: (i) => _c.setType(i == 1 ? kEstTypeCaviste : kEstTypeBar),
        ),
      ),
      _field(
        'app.establishment.name'.tr(),
        true,
        _textField(controller: _name, hint: 'app.establishment.hints.name'.tr(), onChanged: _c.setName, capitalization: TextCapitalization.words),
      ),
      _field(
        'app.establishment.description'.tr(),
        true,
        _textField(controller: _description, hint: 'app.establishment.hints.description'.tr(), onChanged: _c.setDescription, minLines: 4, maxLines: 8),
      ),
      _field(
        'app.establishment.address'.tr(),
        true,
        Column(key: _addressKey, crossAxisAlignment: CrossAxisAlignment.start, children: [
          _textField(
            controller: _address,
            hint: 'app.establishment.hints.address'.tr(),
            onChanged: _onAddressChanged,
            focusNode: _addressFocus,
            capitalization: TextCapitalization.words,
            // L'épingle de p-093. Contrainte : sans elle, `prefixIcon` étire la hauteur du champ.
            prefix: Padding(
              padding: EdgeInsets.only(left: formatWidth(18), right: formatWidth(10)), // retrait et écart de l'épingle
              child: Icon(WsGlyphs.location, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.hintText),
            ),
          ),
          if (_suggestions.isNotEmpty) _suggestionList(),
        ]),
      ),
      // Absents du Figma (p-093 / p-104) : ce que « Contacter » propose côté client, facultatif.
      _field(
        'app.establishment.contact-email'.tr(),
        false,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _textField(controller: _contactEmail, hint: 'app.establishment.hints.contact-email'.tr(), onChanged: _c.setContactEmail, capitalization: TextCapitalization.none, keyboardType: TextInputType.emailAddress),
          if (!s.contactEmailValid) ProFieldError('app.establishment.contact-email-invalid'.tr()),
        ]),
      ),
      _field(
        'app.establishment.contact-phone'.tr(),
        false,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _textField(controller: _contactPhone, hint: 'app.establishment.hints.contact-phone'.tr(), onChanged: _c.setContactPhone, keyboardType: TextInputType.phone),
          if (!s.contactPhoneValid) ProFieldError('app.establishment.contact-phone-invalid'.tr()),
        ]),
      ),
      // Un compte gratuit ne peut pas éditer les tags : une ligne verrouillée ouvre l'abonnement, et le champ n'est plus
      // obligatoire. Les tags déjà enregistrés restent en base, ni effacés ni réécrits.
      _field(
        'app.establishment.tags'.tr(),
        premium,
        premium
            ? Wrap(
                spacing: formatWidth(WsDimens.estTagGap),
                runSpacing: formatHeight(WsDimens.estTagRunGap),
                children: [
                  // Un tap sur une chip posée rouvre la feuille, seul endroit où le catalogue vit.
                  for (final t in s.tags) WsChip(label: t, onTap: () => _pickTags(s.tags)),
                  WsChip(label: '+', onTap: () => _pickTags(s.tags)),
                ],
              )
            : QuotaBanner.tags(),
      ),
      _field(
        'app.establishment.photos'.tr(),
        false,
        Wrap(
          spacing: formatWidth(WsDimens.proPhotoGutter),
          runSpacing: formatHeight(WsDimens.proPhotoGutter),
          children: [
            EstDashedAddBox(side: WsDimens.proPhotoThumb, onTap: _pickPhoto),
            for (final url in s.images)
              _Removable(
                onRemove: () => _c.removeImage(url),
                child: CachedNetworkImage(
                  imageUrl: url,
                  width: formatWidth(WsDimens.proPhotoThumb),
                  height: formatHeight(WsDimens.proPhotoThumb),
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => Container(color: WsColor.surfaceMuted),
                ),
              ),
            for (final f in s.newPhotos)
              _Removable(
                onRemove: () => _c.removeNewPhoto(f),
                child: Image.file(f, width: formatWidth(WsDimens.proPhotoThumb), height: formatHeight(WsDimens.proPhotoThumb), fit: BoxFit.cover),
              ),
          ],
        ),
      ),
      _field('app.establishment.logo'.tr(), false, _logo(s)),
    ]);
  }

  /// `contain` : un logo carré posé sur la case grise de p-093, jamais rogné. Un tap le remplace.
  Widget _logo(EstablishmentFormState s) {
    final Widget? image = s.newLogo != null
        ? Image.file(s.newLogo!, fit: BoxFit.contain)
        : (s.logoUrl != null ? CachedNetworkImage(imageUrl: s.logoUrl!, fit: BoxFit.contain, errorWidget: (_, _, _) => const SizedBox.shrink()) : null);
    if (image == null) return EstDashedAddBox(side: WsDimens.proLogoBox, onTap: _pickLogo);
    return GestureDetector(
      onTap: _pickLogo,
      child: Container(
        width: formatWidth(WsDimens.proLogoBox),
        height: formatHeight(WsDimens.proLogoBox),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: WsColor.proLogoBoxBg, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        child: image,
      ),
    );
  }

  /// Les suggestions, dans la page sous le champ (pas de calque flottant : le formulaire défile). **Aucune maquette ne les
  /// dessine** : l'aspect reprend le champ (fond blanc, contour et rayon du formulaire) et la ligne d'adresse de la fiche.
  Widget _suggestionList() => Container(
        margin: EdgeInsets.only(top: formatHeight(6)),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: WsColor.white,
          border: Border.all(color: WsColor.inputBorder),
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
        ),
        child: Column(children: [
          for (var i = 0; i < _suggestions.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: WsColor.proHourDivider),
            InkWell(
              key: Key('address-suggestion-$i'),
              onTap: () => _pickSuggestion(_suggestions[i]),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: formatWidth(18), vertical: formatHeight(12)),
                child: Row(children: [
                  Icon(WsGlyphs.location, size: formatWidth(WsDimens.estMetaIcon), color: WsColor.hintText),
                  SizedBox(width: formatWidth(10)),
                  Expanded(child: Text(_suggestions[i].label, maxLines: 2, overflow: TextOverflow.ellipsis, style: WsText.regular(14, color: WsColor.navy))),
                ]),
              ),
            ),
          ],
        ]),
      );

  /// `FormClassicField` sans `fieldName` : le libellé et son astérisque rouge sont rendus par
  /// `WsFieldLabel`, et le thème `UiThemeKeys.formField` donne déjà le fond blanc, les coins
  /// arrondis et le placeholder gris de p-093.
  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
    int minLines = 1,
    int maxLines = 1,
    TextCapitalization capitalization = TextCapitalization.sentences,
    TextInputType? keyboardType,
    Widget? prefix,
    FocusNode? focusNode,
  }) =>
      FormClassicField(
        controller: controller,
        focusNode: focusNode,
        hintText: hint,
        isRequired: false,
        minLines: minLines,
        maxLines: maxLines,
        textCapitalization: capitalization,
        keyboardType: keyboardType,
        onChanged: onChanged,
        themeName: UiThemeKeys.formField,
        inputDecoration: prefix == null
            ? null
            : wsInputDecoration.copyWith(prefixIcon: prefix, prefixIconConstraints: const BoxConstraints()),
      );
}

/// Libellé de p-093 (astérisque compris) puis le contrôle.
Widget _field(String label, bool required, Widget child) => Padding(
      padding: EdgeInsets.only(bottom: formatHeight(WsDimens.estSectionGap)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [WsFieldLabel(text: label, required: required), child]),
    );

/// Vignette avec sa croix de retrait. **Inféré** : la croix n'est pas dessinée sur p-093, mais
/// une photo qu'on ne peut plus enlever est un cul-de-sac.
class _Removable extends StatelessWidget {
  final Widget child;
  final VoidCallback onRemove;
  const _Removable({required this.child, required this.onRemove});

  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        ClipRRect(borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), child: child),
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onRemove,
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
      ]);
}

/// Modale p-095, montrée sur les sorties réelles : retour système, changement d'onglet du shell,
/// tap sur les deux icônes d'en-tête. Le changement de SOUS-onglet Informations ↔ Horaires n'en
/// est PAS une : l'état vit dans le contrôleur, il n'y a rien à perdre.
/// `true` = la sortie peut avoir lieu.
Future<bool> confirmLeaveEstablishmentForm(BuildContext context, WidgetRef ref) async {
  if (!ref.read(establishmentFormControllerProvider).dirty) return true;
  final leave = await showWsConfirmDialog(
    context,
    icon: WsGlyphs.warningCircle, // p-095 : « ! » cerclé
    title: 'app.establishment.leave.title'.tr(),
    message: 'app.establishment.leave.message'.tr(),
    confirmLabel: 'utils.continue'.tr(),
    cancelLabel: 'utils.cancel'.tr(),
    destructive: true,
  );
  if (leave) ref.read(establishmentFormControllerProvider.notifier).reset();
  return leave;
}
