import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// p.2 — code de parrainage post-inscription ; « Passer » ou code valide → permissions.
class ReferralCodePage extends StatefulWidget {
  const ReferralCodePage({super.key});
  @override
  State<ReferralCodePage> createState() => _ReferralCodePageState();
}

class _ReferralCodePageState extends State<ReferralCodePage> {
  final _repo = UserRepository();
  String _code = '';
  bool _error = false;

  bool get _complete => _code.length == kReferralLength;

  void _next() => context.router.replaceAll([const PermissionsRoute()]);

  Future<void> _apply() async {
    final ok = await _repo.applyReferredByCode(uid: FirebaseAuth.instance.currentUser!.uid, code: _code);
    if (!mounted) return;
    if (ok) {
      _next();
    } else {
      setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.background,
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sh(12),
            WsPageHeader(
              title: 'app.referral.title'.tr(),
              centerTitle: false,
              showBack: false,
              action: InkWell(onTap: _next, child: Padding(padding: EdgeInsets.all(formatWidth(8)), child: Text('utils.skip'.tr(), style: WsText.semiBold(15)))),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                sh(16),
                AlertMessage(content: 'app.referral.hint'.tr(), type: AlertType.info, themeName: WsThemeKeys.alertMessage),
                sh(24),
                // FormPinCodeField force le clavier numérique : les codes contiennent des lettres.
                PinCodeTextField(
                  appContext: context,
                  length: kReferralLength,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]'))],
                  textStyle: WsText.semiBold(20),
                  cursorColor: WsColor.text,
                  backgroundColor: Colors.transparent,
                  enableActiveFill: true,
                  animationType: AnimationType.fade,
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    borderRadius: BorderRadius.circular(r(14)),
                    fieldHeight: formatWidth(52),
                    fieldWidth: formatWidth(48),
                    activeFillColor: WsColor.surfaceMuted,
                    inactiveFillColor: WsColor.surfaceMuted,
                    selectedFillColor: WsColor.surfaceMuted,
                    activeColor: Colors.transparent,
                    inactiveColor: Colors.transparent,
                    selectedColor: WsColor.primary,
                  ),
                  onChanged: (v) => setState(() {
                    _code = v.toUpperCase();
                    _error = false;
                  }),
                ),
                if (_error) ...[sh(8), Text('app.referral.invalid'.tr(), style: WsText.regular(12, color: WsColor.danger))],
                sh(24),
                Button(text: 'app.referral.use'.tr(), themeName: UiThemeKeys.buttonPrimary, enabled: _complete, onTap: _complete ? _apply : null),
              ]),
            ),
          ]),
        ),
      );
}
