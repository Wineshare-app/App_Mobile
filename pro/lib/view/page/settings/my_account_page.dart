import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:wineshare_pro/controller/contact_update.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// « Mon compte » (CDC : modification des données du profil) : prénom et nom du contact. Le nom et le logo de
/// l'établissement se modifient dans la fiche (onglet Établissement), pas ici. Aucune planche Figma pro.
class MyAccountPage extends ConsumerStatefulWidget {
  const MyAccountPage({super.key});
  @override
  ConsumerState<MyAccountPage> createState() => _MyAccountPageState();
}

class _MyAccountPageState extends ConsumerState<MyAccountPage> {
  late final String _firstInit, _lastInit;
  late final _first = TextEditingController(text: _firstInit);
  late final _last = TextEditingController(text: _lastInit);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userProvider).user;
    _firstInit = user?.firstname ?? '';
    _lastInit = user?.lastname ?? '';
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  bool get _changed => _first.text.trim() != _firstInit.trim() || _last.text.trim() != _lastInit.trim();
  bool get _canSave => !_saving && _changed && _first.text.trim().isNotEmpty && _last.text.trim().isNotEmpty;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await updateContactName(FirebaseFirestore.instance, uid: FirebaseAuth.instance.currentUser!.uid, firstname: _first.text, lastname: _last.text);
    } catch (e, st) {
      debugPrint('compte non enregistré: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    if (mounted) context.router.pop();
  }

  Widget _field(String key, TextEditingController c) => proField(
        'app.kyb.form.$key'.tr(),
        true,
        proTextField(controller: c, hint: 'app.kyb.form.$key-hint'.tr(), capitalization: TextCapitalization.words, onChanged: (_) => setState(() {})),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.background,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(title: 'app.settings.my-account'.tr(), onBack: () => context.router.pop()),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(16), formatWidth(WsDimens.hPadding), formatHeight(24)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_field('first-name', _first), _field('last-name', _last)]),
              ),
            ),
            ProFormFooter(label: 'utils.save'.tr(), enabled: _canSave, loading: _saving, onTap: _save),
          ]),
        ),
      );
}
