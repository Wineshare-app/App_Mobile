import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/avatar_picker.dart';
import 'package:wineshare/util/meta_events.dart';
import 'package:wineshare/view/widget/profile_form.dart';

ProfileFormLabels profileFormLabels() => ProfileFormLabels(
      firstname: 'app.profile.firstname'.tr(),
      lastname: 'app.profile.lastname'.tr(),
      pseudo: 'app.profile.pseudo'.tr(),
      birthdate: 'app.profile.birthdate'.tr(),
      city: 'app.profile.city'.tr(),
      bio: 'app.profile.bio'.tr(),
      ageError: 'app.profile.age-error'.tr(),
      pseudoError: 'app.profile.pseudo-error'.tr(),
    );

class ProfilCompletionPage extends ConsumerStatefulWidget {
  const ProfilCompletionPage({super.key});
  @override
  ConsumerState<ProfilCompletionPage> createState() => _ProfilCompletionPageState();
}

class _ProfilCompletionPageState extends ConsumerState<ProfilCompletionPage> {
  final _repo = UserRepository();
  ProfileFormData _data = ProfileFormData();
  bool _valid = false;
  String? _takenPseudo; // dernier pseudo refusé (déjà pris), en minuscules

  Future<void> _continue() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    try {
      await _repo.updateProfile(
        uid: uid,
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
    await _finish(uid);
  }

  Future<void> _finish(String uid) async {
    await _repo.ensureReferralCode(uid);
    await _repo.markProfilCompleted(uid);
    unawaited(MetaEvents.registrationCompleted(FirebaseAuth.instance.currentUser?.providerData.firstOrNull?.providerId));
    if (mounted) context.router.replaceAll([const ReferralCodeRoute()]);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider).user;
    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(
            title: 'app.profile.title'.tr(),
            centerTitle: false,
            showBack: false,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(16), formatWidth(WsDimens.hPadding), formatHeight(24)),
              child: ProfileForm(
                initial: ProfileFormData(firstname: user?.firstname ?? '', lastname: user?.lastname ?? '', pseudo: user?.pseudo, birthdate: user?.birthdate),
                labels: profileFormLabels(),
                externalPseudoError: _takenPseudo != null && _data.pseudo?.toLowerCase() == _takenPseudo ? 'app.profile.pseudo-taken'.tr() : null,
                avatarUrl: user?.userProfileImage?.compressedUrl ?? user?.userProfileImage?.url,
                onPickAvatar: () => pickAndUploadAvatar(context, _repo),
                onChanged: (d, v) => setState(() {
                  _data = d;
                  _valid = v;
                }),
              ),
            ),
          ),
          Container(
            color: WsColor.surface,
            padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(12)),
            child: Button(text: 'utils.continue'.tr(), themeName: UiThemeKeys.buttonPrimary, enabled: _valid, onTap: _valid ? _continue : null),
          ),
        ]),
      ),
    );
  }
}
