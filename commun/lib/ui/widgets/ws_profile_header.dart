import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../../models/public_profile.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';
import '../theme/ws_theme_keys.dart';
import 'ws_avatar.dart';
import 'ws_expandable_text.dart';
import 'ws_mini_badges.dart';
import 'ws_stat_card.dart';

class WsProfileLabels {
  final String posts, wines, friends, followers, readMore;
  const WsProfileLabels({required this.posts, required this.wines, required this.friends, required this.followers, required this.readMore});
}

/// Identité (avatar 52, nom + mini-badges, ville) — commune aux deux états (Figma 477:4308 / 477:4754).
class _Identity extends StatelessWidget {
  final PublicProfile profile;
  final Widget? subtitle;
  final bool showPseudo;
  const _Identity({required this.profile, this.subtitle, this.showPseudo = false});

  @override
  Widget build(BuildContext context) => Row(children: [
        WsAvatar(url: profile.avatarUrl, size: WsDimens.profileAvatar),
        sw(WsDimens.profileIdentityGap),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Flexible(child: Text(profile.displayName, style: WsText.profileName, maxLines: 1, overflow: TextOverflow.ellipsis)),
              sw(WsDimens.profileNameGap),
              WsMiniBadges(badgeXp: profile.badgeXp),
            ]),
            if (showPseudo && (profile.pseudo?.trim() ?? '').isNotEmpty) ...[
              sh(WsDimens.profileNameGap),
              Text('@${profile.pseudo!.trim()}', key: const ValueKey('profile-pseudo'), style: WsText.profileCity, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            if (subtitle != null) ...[sh(WsDimens.profileNameGap), subtitle!],
          ]),
        ),
      ]);
}

/// Bloc étendu sous la top row (Figma 477:4307 + 477:4358) : identité, 4 stats, bio, CTAs. Bio/ville vides → masquées.
class WsProfileExpanded extends StatelessWidget {
  /// Troncature par défaut de la bio (repliée). Exposé pour que l'appelant (mesure offstage, I1 client)
  /// puisse repasser exactement la même valeur que la copie visible plutôt que de la redupliquer en dur.
  static const int defaultBioMaxLines = 4;
  final PublicProfile profile;
  final WsProfileLabels labels;
  final Widget ctas;
  /// null → bio rendue en entier, sans troncature ni « Lire plus… » (copie de mesure hors écran, I1 client :
  /// la copie visible et la copie mesurée sont deux `Element`s distincts, l'état de pli de l'une n'affecte pas l'autre —
  /// l'appelant doit donc partager son propre état de pli et passer `null` aux deux copies une fois déplié).
  final int? bioMaxLines;
  /// Tap sur « Lire plus… » dans la bio (transmis à `WsExpandableText`).
  final VoidCallback? onBioExpand;

  /// Touches sur « Amis » et « Abonnés » (listes) ; null = carte inerte (profil d'un autre : ses listes ne sont pas lisibles).
  final VoidCallback? onFriendsTap, onFollowersTap;
  const WsProfileExpanded({super.key, required this.profile, required this.labels, required this.ctas, this.bioMaxLines = defaultBioMaxLines, this.onBioExpand, this.onFriendsTap, this.onFollowersTap});

  @override
  Widget build(BuildContext context) {
    final city = profile.city?.trim() ?? '';
    final bio = profile.bio?.trim() ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _Identity(profile: profile, showPseudo: true, subtitle: city.isEmpty ? null : Text(city, key: const ValueKey('profile-city'), style: WsText.profileCity, maxLines: 1, overflow: TextOverflow.ellipsis)),
      sh(WsDimens.profileInnerGap),
      Row(children: [
        for (final (i, s) in [(profile.postCount, labels.posts, null), (profile.wineCount, labels.wines, null), (profile.friendCount, labels.friends, onFriendsTap), (profile.followerCount, labels.followers, onFollowersTap)].indexed) ...[
          if (i > 0) sw(WsDimens.statGap),
          Expanded(child: WsStatCard(value: '${s.$1 < 0 ? 0 : s.$1}', label: s.$2, onTap: s.$3)),
        ],
      ]),
      if (bio.isNotEmpty) ...[
        sh(WsDimens.profileInnerGap),
        Container(
          key: const ValueKey('profile-bio'),
          padding: EdgeInsets.all(formatWidth(WsDimens.bioPadding)),
          decoration: BoxDecoration(color: WsColor.postSurface, borderRadius: BorderRadius.circular(r(WsDimens.profileRadius))),
          child: bioMaxLines == null
              ? Text(bio, style: WsText.profileBio)
              : WsExpandableText(bio, style: WsText.profileBio, readMoreLabel: labels.readMore, maxLines: bioMaxLines!, onExpand: onBioExpand),
        ),
      ],
      sh(WsDimens.profileGap),
      ctas,
    ]);
  }
}

/// État condensé (Figma 477:4754) : identité + « 37 posts · 108 amis ».
class WsProfileCondensed extends StatelessWidget {
  final PublicProfile profile;
  final String subtitle;
  const WsProfileCondensed({super.key, required this.profile, required this.subtitle});

  @override
  Widget build(BuildContext context) => _Identity(profile: profile, subtitle: Text(subtitle, style: WsText.condensedSubtitle, maxLines: 1, overflow: TextOverflow.ellipsis));
}

/// Cible tactile réelle 40×40 pour l'action ⋯ (icône 24 visuelle inchangée, spacing Figma inchangé — I4).
/// `OverflowBox` échappe au plafond de hauteur ambiant : dans `WsProfileTopRow`, la ligne ne fait que
/// 30 px (`topRowHeight`) et un `SizedBox(height: 40)` nu y serait simplement clampé à 30 (les contraintes
/// d'un parent priment toujours) — `OverflowBox` peint/hit-teste son enfant à la taille demandée sans
/// changer la taille que `WsProfileTopRow` remonte à ses propres parents (maxExtent, etc. inchangés).
Widget _actionSlot(Widget? action) => SizedBox(
      width: formatWidth(WsDimens.profileActionSlot),
      child: OverflowBox(
        maxWidth: formatWidth(WsDimens.profileActionSlot), maxHeight: formatWidth(WsDimens.profileActionSlot),
        child: Center(child: action),
      ),
    );

/// Top row (Figma 477:4296) : retour, titre centré, action (icône 24 visuelle, cible tactile 40 — I4).
class WsProfileTopRow extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? action;
  /// `false` dans un onglet racine : rien vers quoi revenir, la flèche (et son emplacement) disparaît.
  final bool showBack;
  const WsProfileTopRow({super.key, required this.title, this.onBack, this.action, this.showBack = true});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: formatHeight(WsDimens.topRowHeight),
        child: Stack(alignment: Alignment.center, children: [
          Center(child: Text(title, style: WsText.feedTitle, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Row(children: [if (showBack) ButtonBack(themeName: WsThemeKeys.backButton, onTap: onBack), const Spacer(), _actionSlot(action)]),
        ]),
      );
}

/// Header épinglé qui passe de l'état étendu (titre + [expanded]) à l'état condensé ([condensed] entre retour et action)
/// selon `shrinkOffset` — un seul fondu (CDC p.5). `expandedHeight` = hauteur mesurée de [expanded] (bio variable).
class WsProfileHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final Widget expanded;
  final double expandedHeight;
  final Widget condensed;
  final VoidCallback? onBack;
  final Widget? action;
  final double topPadding;
  final bool showBack;
  WsProfileHeaderDelegate({required this.title, required this.expanded, required this.expandedHeight, required this.condensed, this.onBack, this.action, required this.topPadding, this.showBack = true});

  @override
  double get maxExtent => topPadding + formatHeight(WsDimens.topRowHeight) + formatHeight(WsDimens.profileGap) + expandedHeight + formatHeight(WsDimens.profileGap);
  @override
  double get minExtent => topPadding + formatHeight(WsDimens.condensedHeight);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = (maxExtent - minExtent).clamp(1, double.infinity);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final condensedT = ((t - 0.6) / 0.4).clamp(0.0, 1.0); // le condensé n'apparaît que sur le dernier tiers
    final expandedT = 1 - (t / 0.6).clamp(0.0, 1.0);
    return Material(
      color: WsColor.feedBackground,
      child: ClipRect(
        child: Padding(
          padding: EdgeInsets.only(top: topPadding, left: formatWidth(WsDimens.hPadding), right: formatWidth(WsDimens.hPadding)),
          child: Stack(children: [
            // Étendu : top row + contenu, translaté vers le haut en scrollant. `IgnorePointer` (comme côté
            // condensé) : `Opacity` ne bloque pas le hit-test à 0, et le bloc reste géométriquement dans la
            // zone condensée à shrinkOffset max (I1).
            Positioned(
              top: -shrinkOffset, left: 0, right: 0,
              child: IgnorePointer(
                ignoring: expandedT == 0,
                child: Opacity(
                  opacity: expandedT,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    WsProfileTopRow(title: title, onBack: onBack, action: action, showBack: showBack),
                    sh(WsDimens.profileGap),
                    expanded,
                  ]),
                ),
              ),
            ),
            // Condensé : identité entre retour et action
            Positioned(
              top: 0, left: 0, right: 0, height: formatHeight(WsDimens.condensedHeight),
              child: IgnorePointer(
                ignoring: condensedT == 0,
                child: Opacity(
                  opacity: condensedT,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: formatHeight(WsDimens.condensedTopPadding)),
                    child: Row(children: [
                      if (showBack) ButtonBack(themeName: WsThemeKeys.backButton, onTap: onBack),
                      if (showBack) sw(WsDimens.profileNameGap),
                      Expanded(child: condensed),
                      _actionSlot(action),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(WsProfileHeaderDelegate old) =>
      old.expandedHeight != expandedHeight || old.expanded != expanded || old.condensed != condensed || old.title != title || old.action != action || old.topPadding != topPadding || old.showBack != showBack;
}
