import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `dartz` n'est pas une dépendance directe : `FormFilePickerField.initialUploadedValue` (ui_kosmos) attend des `Tuple2`.
// ignore: depend_on_referenced_packages
import 'package:dartz/dartz.dart' show Tuple2;
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_claim.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Formulaire KYB : première soumission ([dossier] `null`) ou nouvelle soumission d'un dossier refusé (champs
/// préremplis ; les pièces déjà envoyées sont conservées sauf si le pro les remplace ou les retire).
///
/// Une fois le dossier écrit, c'est le flux `kybDossierProvider` qui change l'écran (`PENDING`) : rien à faire ici.
/// Aucun journal : noms, chemins et erreurs sont des données personnelles (Crashlytics est actif en release).
class KybForm extends ConsumerStatefulWidget {
  final KybDossier? dossier;

  /// Fiche que le pro demande à récupérer (première soumission) ; [onChangeClaim] le ramène à la recherche. À la nouvelle
  /// soumission d'un dossier refusé, la fiche demandée est celle du dossier : elle est rappelée, sans changement possible.
  final EstablishmentModel? claim;
  final VoidCallback? onChangeClaim;

  /// Code postal de l'établissement, déjà validé dans une zone ouverte (première soumission) ; `null` à la nouvelle soumission.
  final String? postalCode;
  const KybForm({super.key, this.dossier, this.claim, this.onChangeClaim, this.postalCode});

  @override
  ConsumerState<KybForm> createState() => _KybFormState();
}

class _KybFormState extends ConsumerState<KybForm> {
  late final TextEditingController _lastName, _firstName, _company;

  /// Fichiers choisis (remplacent la pièce déjà envoyée).
  final Map<KybDoc, PlatformFile> _picked = {};

  /// Pièces déjà envoyées et toujours affichées dans leur champ : retirer ou remplacer une pièce l'en sort.
  late final Set<KybDoc> _kept;
  bool _attempted = false, _busy = false;

  @override
  void initState() {
    super.initState();
    final d = widget.dossier;
    final user = ref.read(userProvider).user;
    _lastName = TextEditingController(text: d?.lastName ?? user?.lastname ?? '');
    _firstName = TextEditingController(text: d?.firstName ?? user?.firstname ?? '');
    _company = TextEditingController(text: d?.companyName ?? '');
    _kept = {...?d?.sentDocs};
  }

  @override
  void dispose() {
    _lastName.dispose();
    _firstName.dispose();
    _company.dispose();
    super.dispose();
  }

  KybFormErrors get _errors => validateKybForm(
        lastName: _lastName.text,
        firstName: _firstName.text,
        companyName: _company.text,
        picked: {for (final e in _picked.entries) e.key: (name: e.value.name, size: e.value.size)},
        alreadySent: _kept,
      );

  void _onPick(KybDoc doc, List<PlatformFile> files) => setState(() {
        _kept.remove(doc);
        final file = files.isEmpty ? null : files.first;
        if (file?.path == null) {
          _picked.remove(doc);
        } else {
          _picked[doc] = file!;
        }
      });

  Future<void> _submit() async {
    if (_busy) return;
    final valid = _errors.isValid;
    setState(() {
      _attempted = true;
      _busy = valid;
    });
    if (!valid) return;
    try {
      final uid = await ref.read(kybUidProvider.future);
      if (uid == null) throw StateError('non connecté');
      await ref.read(kybRepositoryProvider).submit(
            uid: uid,
            lastName: _lastName.text,
            firstName: _firstName.text,
            companyName: _company.text,
            newFiles: {for (final e in _picked.entries) e.key: File(e.value.path!)},
            keepLicense4: _kept.contains(KybDoc.license4),
            resubmission: widget.dossier != null,
            claimEstablishmentId: widget.claim?.id ?? widget.dossier?.claimEstablishmentId,
            postalCode: widget.postalCode,
          );
    } catch (_) {
      EasyLoading.showError('utils.error-default'.tr());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _message(KybFieldError error, {bool doc = false}) => switch (error) {
        KybFieldError.missing => (doc ? 'app.kyb.form.errors.missing-doc' : 'app.kyb.form.errors.missing').tr(),
        KybFieldError.invalidType => 'app.kyb.form.errors.invalid-type'.tr(),
        KybFieldError.tooLarge => 'app.kyb.form.errors.too-large'.tr(),
      };

  Widget _text(String key, TextEditingController controller, KybFieldError? error, {TextCapitalization capitalization = TextCapitalization.words}) =>
      proField(
        'app.kyb.form.$key'.tr(),
        true,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          proTextField(
            controller: controller,
            hint: 'app.kyb.form.$key-hint'.tr(),
            capitalization: capitalization,
            onChanged: (_) {
              if (_attempted) setState(() {});
            },
          ),
          if (error != null) ProFieldError(_message(error)),
        ]),
      );

  Widget _doc(KybDoc doc, KybFieldError? error) => proField(
        'app.kyb.form.${doc.name}'.tr(),
        doc.required,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FormFilePickerField(
            allowMultiple: false,
            allowedExtensions: kKybExtensions,
            themeName: UiThemeKeys.formField,
            initialUploadedValue: _kept.contains(doc) ? [Tuple2('app.kyb.form.already-sent'.tr(), widget.dossier!.docPath(doc)!)] : null,
            onChanged: (files) => _onPick(doc, files),
          ),
          if (error != null) ProFieldError(_message(error, doc: true)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final errors = _attempted ? _errors : const KybFormErrors();
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sh(12),
            Text('app.kyb.form.title'.tr(), style: WsText.display(24)),
            sh(8),
            Text('app.kyb.form.intro'.tr(), style: WsText.bodySecondary),
            if (widget.claim != null) ...[sh(12), KybClaimBanner(name: widget.claim!.name, onChange: widget.onChangeClaim)],
            if (widget.claim == null && widget.dossier?.claimEstablishmentId != null) ...[sh(12), _ClaimedBanner(id: widget.dossier!.claimEstablishmentId!)],
            sh(12),
            Text('utils.mandatory-fields'.tr(), style: WsText.caption.copyWith(color: _attempted && !errors.isValid ? WsColor.danger : null)),
            sh(16),
            _text('last-name', _lastName, errors.lastName),
            _text('first-name', _firstName, errors.firstName),
            _text('company', _company, errors.companyName, capitalization: TextCapitalization.sentences),
            Text('app.kyb.form.file-hint'.tr(), style: WsText.caption),
            sh(12),
            for (final doc in KybDoc.values) _doc(doc, errors.docs[doc]),
            sh(8),
          ]),
        ),
      ),
      ProFormFooter(label: 'app.kyb.form.submit'.tr(), enabled: !_busy, loading: _busy, onTap: _submit),
    ]);
  }
}

/// Fiche demandée par un dossier refusé, rappelée sans changement possible (omise tant que son nom n'est pas lu).
class _ClaimedBanner extends ConsumerWidget {
  final String id;
  const _ClaimedBanner({required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(claimedEstablishmentNameProvider(id)).valueOrNull;
    return name == null ? const SizedBox.shrink() : KybClaimBanner(name: name);
  }
}
