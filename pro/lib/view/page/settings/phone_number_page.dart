import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/controller/contact_update.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Numéro de téléphone du contact (Profil > Sécurité) : simple champ, facultatif, JAMAIS vérifié par SMS — à la
/// différence de `ChangePhonePage` du skeleton (partagée avec l'app `client`), volontairement PAS utilisée ici.
/// Un pro ne se connecte jamais par téléphone (seulement Google/Apple) : rien n'exige que son numéro soit lié à
/// Firebase Auth, contrainte qui empêcherait un pro et un particulier d'utiliser le même numéro (`app_router.dart`).
class PhoneNumberPage extends ConsumerStatefulWidget {
  const PhoneNumberPage({super.key});
  @override
  ConsumerState<PhoneNumberPage> createState() => _PhoneNumberPageState();
}

class _PhoneNumberPageState extends ConsumerState<PhoneNumberPage> {
  late final PhoneNumber? _initial;
  PhoneNumber? _current;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userProvider).user;
    _initial = user?.phoneNumber ?? (user?.phone == null ? null : PhoneNumber(phoneNumber: user!.phone));
    _current = _initial;
  }

  bool get _changed => _current?.phoneNumber?.trim() != _initial?.phoneNumber?.trim();

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await updateContactPhone(FirebaseFirestore.instance, uid: FirebaseAuth.instance.currentUser!.uid, number: _current);
    } catch (e, st) {
      debugPrint('numéro non enregistré: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    if (mounted) context.router.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.background,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(title: 'package.settings.node.phone-number.title'.tr(), onBack: () => context.router.pop()),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(16), formatWidth(WsDimens.hPadding), formatHeight(24)),
                child: FormPhoneNumberField(
                  initialValue: _initial,
                  fieldName: 'package.field.auth.phone.title'.tr(),
                  hintText: 'package.field.auth.phone.hint'.tr(),
                  onChanged: (v) => setState(() => _current = v),
                ),
              ),
            ),
            ProFormFooter(label: 'utils.save'.tr(), enabled: !_saving && _changed, loading: _saving, onTap: _save),
          ]),
        ),
      );
}
