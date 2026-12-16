import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/view/widget/invite_card.dart';

/// p.57 — solde VIP, code de parrainage à partager, règles d'attribution (logique de crédit = brique 6).
class ReferralPage extends ConsumerWidget {
  const ReferralPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(userProvider).userAppData as UserAppData?;
    final code = data?.referralCode ?? '';
    Future<void> share() => showInviteSheet(context, code: code);

    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: 'app.settings.referral'.tr()),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(16), formatWidth(WsDimens.hPadding), formatHeight(24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(20), vertical: formatHeight(20)),
                  decoration: BoxDecoration(color: WsColor.vipLight, border: Border.all(color: WsColor.vip, width: 2), borderRadius: BorderRadius.circular(r(WsDimens.radiusCard))),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(WsGlyphs.crown, color: WsColor.vip, size: formatWidth(28)),
                      sw(8),
                      Text('${data?.vipPoints ?? 0}', style: WsText.display(28, color: WsColor.vip)),
                      sw(6),
                      Text('app.referral.points'.tr(), style: WsText.regular(15, color: WsColor.textSecondary)),
                    ]),
                    sh(12),
                    Text('app.referral.balance-hint'.tr(), style: WsText.bodySecondary, textAlign: TextAlign.center),
                  ]),
                ),
                sh(24),
                Text('app.referral.my-code'.tr(), style: WsText.medium(15)),
                sh(10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(18), vertical: formatHeight(16)),
                  decoration: BoxDecoration(color: WsColor.surface, border: Border.all(color: WsColor.border), borderRadius: BorderRadius.circular(r(WsDimens.radiusField))),
                  child: Row(children: [
                    Expanded(child: Text(code, style: WsText.semiBold(18).copyWith(letterSpacing: 2))),
                    InkWell(onTap: share, child: Icon(WsGlyphs.exportArrow, color: WsColor.primary, size: formatWidth(22))),
                  ]),
                ),
                sh(16),
                Button(
                  themeName: UiThemeKeys.buttonPrimary,
                  onTap: share,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(WsGlyphs.exportArrow, color: WsColor.white, size: formatWidth(20)),
                    sw(10),
                    Text('app.referral.invite'.tr(), style: WsText.button),
                  ]),
                ),
                sh(24),
                Text('app.referral.how'.tr(), style: WsText.display(20, color: WsColor.primaryDark)),
                sh(12),
                _Rule(icon: Iconsax.people, text: 'app.referral.rule-friend'.tr()),
                sh(10),
                _Rule(icon: WsGlyphs.camera, text: 'app.referral.rule-tasting'.tr()),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Rule({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: formatWidth(18), vertical: formatHeight(16)),
        decoration: BoxDecoration(color: WsColor.surface, border: Border.all(color: WsColor.border), borderRadius: BorderRadius.circular(r(WsDimens.radiusField))),
        child: Row(children: [
          Icon(icon, color: WsColor.primary, size: formatWidth(22)),
          sw(12),
          Expanded(child: Text(text, style: WsText.body)),
        ]),
      );
}
