import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/util/avatar_picker.dart';
import 'package:wineshare/view/page/onboarding/profil_completion_page.dart';
import 'package:wineshare/view/widget/profile_form.dart';

/// p.32 — édition du profil ; retour avec saisie non enregistrée → modale p.38.
class MyAccountPage extends ConsumerStatefulWidget {
  const MyAccountPage({super.key});
  @override
  ConsumerState<MyAccountPage> createState() => _MyAccountPageState();
}

class _MyAccountPageState extends ConsumerState<MyAccountPage> {
  final _repo = UserRepository();
  ProfileFormData _data = ProfileFormData();
  bool _valid = false;
  bool _dirty = false;
  String? _takenPseudo; // dernier pseudo refusé (déjà pris), en minuscules
  bool _seeded = false; // ProfileForm émet une première fois ses valeurs initiales : pas une modification

  bool get _canSave => _valid && _dirty;

  Future<void> _save() async {
    try {
      await _repo.updateProfile(
        uid: FirebaseAuth.instance.currentUser!.uid,
        firstname: _data.firstname.trim(),
        lastname: _data.lastname.trim(),
        pseudo: _data.pseudo?.trim(),
        birthdate: _data.birthdate,
        city: _data.city?.trim(),
        bio: _data.bio?.trim(),
      );
    } on PseudoTakenException {
      if (mounted) setState(() => _takenPseudo = _data.pseudo?.trim().toLowerCase());
      return;
    } catch (_) {
      EasyLoading.showError('app.feed.action-failed'.tr());
      return;
    }
    if (mounted) context.router.popForced(); // pop() passe par maybePop → bloqué par PopScope(canPop: false)
  }

  Future<void> _onBack() async {
    final leave = !_dirty ||
        await showWsConfirmDialog(
          context,
          icon: WsGlyphs.warningCircle,
          title: 'app.settings.leave.title'.tr(),
          message: 'app.settings.leave.message'.tr(),
          confirmLabel: 'utils.continue'.tr(),
          cancelLabel: 'utils.cancel'.tr(),
          destructive: true,
        );
    if (leave && mounted) context.router.popForced();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider).user;
    final appData = ref.watch(userProvider).userAppData as UserAppData?;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: WsColor.background,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(title: 'app.settings.my-account'.tr(), onBack: _onBack),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(16), formatWidth(WsDimens.hPadding), formatHeight(24)),
                child: ProfileForm(
                  initial: ProfileFormData(
                    firstname: user?.firstname ?? '',
                    lastname: user?.lastname ?? '',
                    pseudo: user?.pseudo,
                    birthdate: user?.birthdate,
                    city: appData?.city,
                    bio: appData?.bio,
                  ),
                  labels: profileFormLabels(),
                  externalPseudoError: _takenPseudo != null && _data.pseudo?.toLowerCase() == _takenPseudo ? 'app.profile.pseudo-taken'.tr() : null,
                  avatarUrl: user?.userProfileImage?.compressedUrl ?? user?.userProfileImage?.url,
                  onPickAvatar: () => pickAndUploadAvatar(context, _repo),
                  onChanged: (d, v) => setState(() {
                    _data = d;
                    _valid = v;
                    _dirty = _seeded;
                    _seeded = true;
                  }),
                ),
              ),
            ),
            Container(
              color: WsColor.surface,
              padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(12)),
              child: Button(text: 'utils.save'.tr(), themeName: UiThemeKeys.buttonPrimary, enabled: _canSave, onTap: _canSave ? _save : null),
            ),
          ]),
        ),
      ),
    );
  }
}
