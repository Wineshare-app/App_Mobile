import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show isFounderProvider, isPremiumProvider;
import 'package:wineshare_pro/provider/founder_provider.dart';
import 'package:wineshare_pro/provider/premium_provider.dart';
import 'package:wineshare_pro/repository/premium_gateway.dart' show PremiumPlan, PremiumPlanKind, PremiumTrial;
import 'package:wineshare_pro/routes/app_router.gr.dart';

/// Ouvre p-097 au-dessus de tout (route racine plein écran), d'où qu'on vienne : Paramètres, bandeaux de
/// quota, « Abonnement requis ».
void openPremium(BuildContext context) => context.router.root.push(const PremiumRoute());

/// « Passez à l'offre Premium » (p-097). Trois états :
/// - compte abonné (entitlement ou fiche) : « Vous êtes abonné Premium » et le lien de gestion du store ;
/// - sinon, RevenueCat configuré : une carte par formule de l'offre du store (Fondateur tant qu'elle est ouverte, Premium
///   mensuel, Premium annuel), son bouton d'achat, et « Restaurer » ;
/// - sinon (build sans clé, ou store sans formule) : les avantages, « indisponible pour le moment » et « Réessayer ».
///
/// Le montant mis en avant est toujours celui du store (App Store 3.1.2 : le prix débité est le plus visible) ; le HT de la
/// grille n'est rappelé qu'en petit, dessous, et doit suivre les prix réglés dans les stores.
class PremiumPage extends ConsumerStatefulWidget {
  const PremiumPage({super.key});

  static const _perks = ['profile', 'events', 'promotions', 'search', 'posts', 'stats'];

  @override
  ConsumerState<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends ConsumerState<PremiumPage> {
  /// Une opération du store est en cours : tous les boutons sont verrouillés.
  bool _busy = false;

  // Build sans clé RevenueCat : aucun achat ni restauration possible.
  static void _unavailable() => EasyLoading.showToast('app.premium.unavailable'.tr());

  /// Un achat annulé par l'utilisateur ne lève rien (la passerelle répond `false`) : aucun message. Sinon la
  /// page passe seule à « Vous êtes abonné Premium » (flux du SDK).
  Future<void> _subscribe(PremiumPlan plan) => _run(() => ref.read(premiumGatewayProvider).purchase(plan));

  Future<void> _restore() => _run(() async {
        final info = await ref.read(premiumGatewayProvider).restore();
        if (!info.active) EasyLoading.showToast('app.premium.restore-none'.tr());
      });

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e, st) {
      debugPrint('abonnement Premium: $e\n$st');
      EasyLoading.showError('utils.error-default'.tr());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final premium = ref.watch(isPremiumProvider);
    final founder = ref.watch(isFounderProvider);
    final live = ref.watch(premiumGatewayProvider).available;
    // Les formules ne servent qu'à un compte non abonné. La formule Fondateur exige en plus que le package soit dans
    // l'offre ET que la formule soit ouverte (date, places, compte : `founderOpenProvider`, échec fermé).
    final offer = live && !premium ? ref.watch(premiumPlansProvider) : null;
    final plans = offer?.valueOrNull ?? const <PremiumPlan>[];
    final founderOpen = plans.any((p) => p.kind == PremiumPlanKind.founder) && ref.watch(founderOpenProvider);
    final shown = [for (final p in plans) if (p.kind != PremiumPlanKind.founder || founderOpen) p];
    final manageUrl = ref.watch(premiumInfoProvider).valueOrNull?.manageUrl;
    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(
            title: 'app.premium.title'.tr(),
            titleStyle: WsText.display(18, color: WsColor.primaryFeed),
            leading: GestureDetector(
              onTap: () => context.router.pop(),
              child: Icon(WsGlyphs.close, size: formatWidth(24), color: WsColor.navy),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
              child: Column(children: [
                sh(24),
                // À FOURNIR : logo « WS » doré de p-097, absent des dépôts ; logo de l'app en attendant.
                ClipRRect(
                  borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
                  child: Image.asset('assets/images/app_logo.jpg', width: formatWidth(88), height: formatWidth(88)),
                ),
                sh(16),
                Text('app.premium.name'.tr(), style: WsText.display(20, color: WsColor.navy), textAlign: TextAlign.center),
                sh(6),
                Text('app.premium.tagline'.tr(), style: WsText.regular(13, color: WsColor.postDescription), textAlign: TextAlign.center),
                sh(20),
                // Badge à vie du fondateur : affiché abonné ou non (l'abonnement a pu expirer).
                if (founder) ...[WsVipPill(label: 'app.premium.founder-badge'.tr()), sh(20)],
                if (premium) ...[
                  _OfferCard(badge: 'app.premium.badge'.tr(), children: [
                    Text('app.premium.active'.tr(), style: WsText.bold(24, color: WsColor.navy)),
                    sh(12),
                    ..._perkRows(_standardPerks),
                  ]),
                  sh(16),
                  // Sans lien (Premium lu sur la fiche seulement, SDK éteint) : rien à gérer depuis l'app.
                  if (manageUrl != null) _secondaryButton('app.premium.manage'.tr(), () => launchUrl(Uri.parse(manageUrl), mode: LaunchMode.externalApplication)),
                ] else ...[
                  if (offer?.isLoading ?? false)
                    Padding(padding: EdgeInsets.symmetric(vertical: formatHeight(24)), child: const CircularProgressIndicator(color: WsColor.primary))
                  else if (shown.isEmpty) ...[
                    // Aucune formule à vendre (build sans clé, ou store injoignable ou vide) : ni prix, ni bouton d'achat.
                    _OfferCard(badge: 'app.premium.badge'.tr(), children: _perkRows(_standardPerks)),
                    sh(16),
                    Text('app.premium.unavailable'.tr(), style: _note, textAlign: TextAlign.center),
                    sh(10),
                    if (live) ...[_primaryButton('app.premium.retry'.tr(), () => ref.invalidate(premiumPlansProvider)), sh(10)],
                  ] else
                    for (final plan in shown) ...[_planCard(plan), sh(16)],
                ],
                // Aussi pour un compte abonné (p-097), sous « Gérer » quand il existe.
                if (premium && manageUrl != null) sh(10),
                _secondaryButton('app.premium.restore'.tr(), live ? _restore : _unavailable),
                sh(20),
                Text('app.premium.legal'.tr(args: [_account, _account]), style: _legal, textAlign: TextAlign.center),
                sh(14),
                Wrap(alignment: WrapAlignment.center, children: [
                  _link(context, 'package.settings.node.link.legal-notice', 'legal-notice'),
                  Text(' · ', style: _legal),
                  _link(context, 'package.settings.node.link.privacy-policy', 'privacy-policy'),
                  Text(' · ', style: _legal),
                  _link(context, 'app.premium.cgvu', 'cgvu'),
                ]),
                sh(24),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  /// Compte débité, nommé « Apple » sur iOS (mention attendue par l'App Store).
  static String get _account => defaultTargetPlatform == TargetPlatform.iOS ? 'Apple' : 'store';

  Widget _primaryButton(String text, FutureOr<void> Function() onTap) => Button(
        text: text,
        themeName: UiThemeKeys.buttonPrimary,
        onTap: onTap,
        enabled: !_busy,
        height: formatHeight(WsDimens.publishButtonHeight),
        width: double.infinity,
        decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        buttonTextStyle: WsText.publishButton,
      );

  /// Durée d'essai du produit, au singulier ou au pluriel : « 30 jours d'essai gratuit », « 1 mois d'essai gratuit ».
  static String _trialLabel(PremiumTrial t) => 'app.premium.trial.${t.unit.name}'.plural(t.count);

  /// Même durée, pour le Fondateur : « 3 mois offerts ».
  static String _freeLabel(PremiumTrial t) => 'app.premium.free.${t.unit.name}'.plural(t.count);

  Widget _planCard(PremiumPlan plan) => switch (plan.kind) {
        PremiumPlanKind.founder => _founderCard(plan),
        PremiumPlanKind.monthly => _monthlyCard(plan),
        PremiumPlanKind.annual => _annualCard(plan),
      };

  /// Lignes d'essai : seulement si le produit du store déclare une période gratuite (`plan.trial`).
  Widget _founderCard(PremiumPlan plan) {
    final trial = plan.trial;
    return _OfferCard(badge: 'app.premium.plan.founder.badge'.tr(), children: [
      Text('app.premium.plan.founder.title'.tr(), style: WsText.bold(24, color: WsColor.navy)),
      sh(4),
      Text('app.premium.plan.founder.subtitle'.tr(), style: _note),
      sh(12),
      if (trial != null) ...[Text('app.premium.then'.tr(args: [_freeLabel(trial)]), style: WsText.regular(14, color: WsColor.navy)), sh(4)],
      _priceRow(plan.priceString, 'app.premium.plan.founder.period'.tr()),
      sh(4),
      Text('app.premium.plan.founder.ht'.tr(), style: _legal),
      Text('app.premium.plan.founder.note'.tr(), style: _note),
      sh(12),
      ..._perkRows([for (final k in ['standard', 'badge', 'launch', 'price']) 'app.premium.plan.founder.perks.$k'.tr()]),
      _primaryButton('app.premium.plan.founder.cta'.tr(), () => _subscribe(plan)),
    ]);
  }

  /// Porte les six avantages de l'offre Premium (la grille), que les deux autres cartes reprennent d'une ligne.
  Widget _monthlyCard(PremiumPlan plan) {
    final trial = plan.trial;
    return _OfferCard(badge: 'app.premium.badge'.tr(), children: [
      Text('app.premium.plan.monthly.tagline'.tr(), style: WsText.bold(18, color: WsColor.navy)),
      sh(12),
      if (trial != null) ...[Text('app.premium.then'.tr(args: [_trialLabel(trial)]), style: WsText.regular(14, color: WsColor.navy)), sh(4)],
      _priceRow(plan.priceString, 'app.premium.plan.monthly.period'.tr()),
      sh(4),
      Text('app.premium.plan.monthly.ht'.tr(), style: _legal),
      Text('app.premium.plan.monthly.note'.tr(), style: _note),
      sh(12),
      ..._perkRows(_standardPerks),
      _primaryButton(trial != null ? 'app.premium.plan.monthly.cta-trial'.tr() : 'app.premium.subscribe'.tr(), () => _subscribe(plan)),
    ]);
  }

  Widget _annualCard(PremiumPlan plan) {
    final trial = plan.trial;
    return _OfferCard(badge: 'app.premium.badge'.tr(), children: [
      Text('app.premium.plan.annual.tagline'.tr(), style: WsText.bold(18, color: WsColor.navy)),
      sh(6),
      Text('app.premium.plan.annual.offer'.tr(), style: WsText.semiBold(13, color: WsColor.badgeGold)),
      sh(12),
      _priceRow(plan.priceString, 'app.premium.plan.annual.period'.tr()),
      sh(4),
      Text('app.premium.plan.annual.ht'.tr(), style: _legal),
      sh(12),
      ..._perkRows([
        'app.premium.plan.annual.perks.standard'.tr(),
        'app.premium.plan.annual.perks.months'.tr(),
        if (trial != null) _trialLabel(trial),
      ]),
      _primaryButton('app.premium.plan.annual.cta'.tr(), () => _subscribe(plan)),
    ]);
  }

  Widget _secondaryButton(String text, FutureOr<void> Function() onTap) => Button(
        text: text,
        themeName: UiThemeKeys.buttonSecondary,
        onTap: onTap,
        enabled: !_busy,
        height: formatHeight(WsDimens.publishButtonHeight),
        width: double.infinity,
        decoration: BoxDecoration(
          color: WsColor.surface,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.secondaryButtonBorder),
        ),
        buttonTextStyle: WsText.publishButtonSecondary,
      );

  /// Mêmes pages légales que les Paramètres.
  Widget _link(BuildContext context, String key, String info) => GestureDetector(
        onTap: () => context.router.pushNamed('legal-information/$info'),
        child: Text(
          key.tr(),
          style: WsText.regular(11, color: WsColor.primaryFeed).copyWith(decoration: TextDecoration.underline, decorationColor: WsColor.primaryFeed),
        ),
      );
}

TextStyle get _legal => WsText.regular(11, color: WsColor.postDescription);

/// Précisions sous un prix ou un titre de carte.
TextStyle get _note => WsText.regular(13, color: WsColor.postDescription);

/// Les six avantages de l'offre Premium (clés `app.premium.perks.*`), dans l'ordre de la grille.
List<String> get _standardPerks => [for (final k in PremiumPage._perks) 'app.premium.perks.$k'.tr()];

/// Prix du store ([PremiumPlan.priceString]) et sa période.
Widget _priceRow(String price, String period) => Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
      Text(price, style: WsText.bold(36, color: WsColor.navy)),
      sw(6),
      Flexible(child: Text(period, style: WsText.regular(14, color: WsColor.postDescription))),
    ]);

List<Widget> _perkRows(List<String> labels) => [
      for (final label in labels)
        Padding(
          padding: EdgeInsets.only(bottom: formatHeight(10)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(WsGlyphs.check, size: formatWidth(18), color: WsColor.primaryFeed),
            sw(12),
            Expanded(child: Text(label, style: WsText.regular(14, color: WsColor.navy))),
          ]),
        ),
    ];

/// Carte dorée d'une formule : pastille [badge], puis [children]. Couleurs : fond
/// `eventMemberBg`, bordure et pastille dans les dorés existants.
class _OfferCard extends StatelessWidget {
  final String badge;
  final List<Widget> children;
  const _OfferCard({required this.badge, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(formatWidth(20)),
        decoration: BoxDecoration(
          color: WsColor.eventMemberBg,
          borderRadius: BorderRadius.circular(r(WsDimens.radiusSheet)),
          border: Border.all(color: WsColor.badgeGold),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(10), vertical: formatHeight(4)),
            decoration: BoxDecoration(color: WsColor.vipLight, borderRadius: BorderRadius.circular(r(WsDimens.radiusChip))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(WsGlyphs.crown, size: formatWidth(12), color: WsColor.badgeGold),
              sw(4),
              Text(badge, style: WsText.semiBold(11, color: WsColor.badgeGold)),
            ]),
          ),
          sh(10),
          ...children,
        ]),
      );
}
