import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'ws_color.dart';

abstract class WsText {
  static const String bodyFont = 'Poppins';
  static const String displayFont = 'Merriweather Sans'; // Figma 477:5284 (« Accueil » 15 Bold) et 477:5283 (« Commentaires » 25 Bold)
  static const String displayPackage = 'commun';

  static TextStyle _style(double size, FontWeight weight, Color color, {String family = bodyFont, String? package}) =>
      TextStyle(fontSize: sp(size), fontWeight: weight, color: color, fontFamily: family, package: package);

  static TextStyle regular(double size, {Color color = WsColor.text}) => _style(size, FontWeight.w400, color);
  static TextStyle medium(double size, {Color color = WsColor.text}) => _style(size, FontWeight.w500, color);
  static TextStyle semiBold(double size, {Color color = WsColor.text}) => _style(size, FontWeight.w600, color);
  static TextStyle bold(double size, {Color color = WsColor.text}) => _style(size, FontWeight.w700, color);
  static TextStyle display(double size, {Color color = WsColor.text, FontWeight weight = FontWeight.w700}) =>
      _style(size, weight, color, family: displayFont, package: displayPackage);

  /// « Paramètres », « Profil », « Code de parrainage » (p.2, p.3, p.31)
  static TextStyle get pageTitle => display(28);
  /// Titres centrés des sous-pages en vert (p.32 « Mon compte », p.33 « Sécurité »)
  static TextStyle get subPageTitle => semiBold(16, color: WsColor.primaryDark);
  static TextStyle get sectionTitle => semiBold(15);
  static TextStyle get body => regular(14);
  static TextStyle get bodySecondary => regular(13, color: WsColor.textSecondary);
  static TextStyle get caption => regular(11, color: WsColor.textSecondary);
  static TextStyle get button => semiBold(15, color: WsColor.white);
  static TextStyle get buttonSecondary => semiBold(15);
  static TextStyle get fieldLabel => medium(13);
  static TextStyle get hint => regular(14, color: WsColor.textMuted);
  static TextStyle get link => semiBold(14, color: WsColor.primaryDark);

  // ---- Feed « Accueil » (Figma 477:5284 / 477:5283 / 477:5118 / 477:5266)
  static TextStyle get feedTitle => display(15, color: WsColor.primaryFeed);
  static TextStyle get sheetTitle => display(25, color: WsColor.navy);
  static TextStyle get postName => medium(16, color: WsColor.navy);
  /// Vin dégusté sous les actions d'une carte : plus discret que le nom de l'auteur ([postName]), qu'il ne faut pas réduire.
  static TextStyle get postWineName => medium(13, color: WsColor.navy);
  static TextStyle get postPlace => medium(12, color: WsColor.linkBlue);
  static TextStyle get postMeta => regular(12, color: WsColor.navy65);
  static TextStyle get postCount => regular(12, color: WsColor.navy50);
  static TextStyle get postLikeCount => regular(12, color: WsColor.navy); // compteur de j'aime : opacité 1 (commentaires et partages : postCount, 0,5)
  static TextStyle get postAction => medium(12, color: WsColor.navy);
  static TextStyle get postBody => regular(12, color: WsColor.postDescription).copyWith(height: 16 / 12);
  static TextStyle get postReadMore => medium(12, color: WsColor.postDescription).copyWith(height: 16 / 12);
  /// Vin et lieu sur le bandeau dégradé d'une vignette de la grille Publications (WsPostTile) — texte blanc, la photo dessous varie.
  static TextStyle get postTileWine => semiBold(12, color: WsColor.white);
  static TextStyle get postTilePlace => regular(11, color: WsColor.white70);
  static TextStyle get commentName => medium(15, color: WsColor.navy);
  static TextStyle get commentTime => regular(10, color: WsColor.navy50).copyWith(letterSpacing: -0.3);
  static TextStyle get commentBody => regular(12, color: WsColor.navy).copyWith(height: 18 / 12);
  static TextStyle get commentInput => regular(13, color: WsColor.navy).copyWith(height: 23 / 13);
  static TextStyle get mention => medium(13, color: WsColor.linkBlue);
  /// Action sheet iOS (SF Pro dans Figma → police de l'app, écart assumé)
  static TextStyle get actionSheetTitle => semiBold(17, color: WsColor.black).copyWith(letterSpacing: -0.43);
  static TextStyle get actionLabel => medium(17, color: WsColor.black).copyWith(letterSpacing: -0.43);

  // ---- Publication dégustation
  static TextStyle get formLabel => medium(12, color: WsColor.navy);
  static TextStyle get formLabelHint => regular(12, color: WsColor.navy); // « (optionnel) »
  static TextStyle get formValue => regular(14, color: WsColor.navy);
  static TextStyle get formHint => regular(14, color: WsColor.hintText);
  static TextStyle get formCardTitle => semiBold(14, color: WsColor.navy);
  static TextStyle get formSubtitle => regular(10, color: WsColor.formSubtitle).copyWith(height: 17 / 10);
  static TextStyle get formLink => semiBold(10, color: WsColor.primaryFeed).copyWith(height: 17 / 10);
  static TextStyle get ratingValue => regular(12, color: WsColor.navy).copyWith(height: 17 / 12); // « 4/5 »
  static TextStyle get publishButton => semiBold(14, color: WsColor.white);
  static TextStyle get publishButtonSecondary => semiBold(14, color: WsColor.navy);
  static TextStyle get successTitle => display(18, color: WsColor.primaryFeed);
  static TextStyle get successMessage => regular(12, color: WsColor.formSubtitle).copyWith(height: 16 / 12);
  static TextStyle get successPlace => bold(12, color: WsColor.primaryFeed).copyWith(height: 16 / 12);
  static TextStyle get cameraChip => regular(13, color: WsColor.white);
  static TextStyle get cameraHint => regular(13, color: WsColor.white);
  static TextStyle get cropperTitle => medium(16, color: WsColor.white);
  static TextStyle get cropperTool => medium(8, color: WsColor.white);
  static TextStyle get cropperToolMuted => regular(8, color: WsColor.cropperMuted);
  static TextStyle get cropperRatio => regular(18, color: WsColor.white);

  // ---- Profil particulier
  static TextStyle get profileName => display(16, color: WsColor.navy); // « Anna Clark »
  static TextStyle get profileCity => regular(12, color: WsColor.navy65).copyWith(height: 16 / 12);
  static TextStyle get statValue => semiBold(14, color: WsColor.primaryFeed); // « 37 »
  static TextStyle get statLabel => regular(12, color: WsColor.postDescription); // « Posts »
  static TextStyle get profileBio => postBody; // 12 / 16, #5A6575
  static TextStyle get tabLabel => medium(12, color: WsColor.primaryFeed); // onglet actif
  static TextStyle get tabLabelInactive => medium(12, color: WsColor.tabInactive);
  static TextStyle get condensedSubtitle => regular(12, color: WsColor.navy65); // « 37 posts · 108 amis »
  static TextStyle get tastingPlace => bold(12, color: WsColor.navy); // « Le Barav »
  static TextStyle get tastingCity => regular(10, color: WsColor.postDescription).copyWith(height: 16 / 10);
  static TextStyle get tastingBody => regular(10, color: WsColor.postDescription).copyWith(height: 15 / 10);
  static TextStyle get badgeTitle => display(16, color: WsColor.primaryFeed); // « Sommelier » (carte)
  static TextStyle get badgeSubtitle => regular(12, color: WsColor.postDescription); // « Niveau Expert »
  static TextStyle get badgeXp => regular(10, color: WsColor.postDescription); // « 43/200 XP »
  static TextStyle get sheetBadgeTitle => display(24, color: WsColor.primaryFeed); // « Sommelier » (sheet)
  static TextStyle get sheetLevelIndex => semiBold(12, color: WsColor.navy); // « Niveau 3/5 »
  static TextStyle get sheetDescription => regular(12, color: WsColor.postDescription);
  static TextStyle get progressTitle => semiBold(12, color: WsColor.navy); // « Progression vers Maître »
  static TextStyle get progressHint => regular(10, color: WsColor.postDescription); // « Encore 157 points… »
  static TextStyle get sheetSection => display(16, color: WsColor.primaryFeed); // « Tous les niveaux »
  static TextStyle get levelName => semiBold(13, color: WsColor.navy);
  static TextStyle get levelNameLocked => semiBold(13, color: WsColor.levelLocked);
  static TextStyle get levelCondition => regular(10, color: WsColor.postDescription); // « Goûter 10 vins différents »
  static TextStyle get levelMention => regular(10, color: WsColor.primaryFeed); // « Badge visible sur le profil »
  static TextStyle get levelMentionLocked => regular(10, color: WsColor.levelLocked);

  // ---- Fiche établissement U4.5 — tailles et couleurs relevées au pixel sur les rendus PNG
  // des frames (get_screenshot) : « rendu-matché » = largeur d'encre comparée aux candidats.
  static TextStyle get estName => display(18, color: WsColor.navy); // « Le Barav » — MWSans Bold 18, interligne 23
  static TextStyle get estMeta => formSubtitle; // horaires et adresse — Poppins 10 / 17, #5A6575
  static TextStyle get estTag => medium(11, color: WsColor.primaryFeed); // tags d'ambiance (poids 400/500 ambigu)
  static TextStyle get estPartnerBadge => medium(11, color: WsColor.white); // badge « Partenaire » sur l'image
  static TextStyle get estSection => feedTitle; // « La carte des vins », « Avis » — MWSans Bold 15, primaryFeed
  static TextStyle get estCounter => formSubtitle; // « 3 / 27 », « sur 86 avis » — Poppins 10, #5A6575
  static TextStyle get estHeaderRating => regular(10, color: WsColor.navy); // « 4/5 » de l'en-tête
  static TextStyle get estRating => semiBold(12, color: WsColor.postDescription); // « 4,2 » de la section Avis
  static TextStyle get estDescription => postBody; // Poppins 12 / 16, #5A6575 — correspondance exacte
  static TextStyle get estReadMore => medium(12, color: WsColor.primaryFeed).copyWith(height: 16 / 12); // « voir plus »
  static TextStyle get wineName => semiBold(13, color: WsColor.navy).copyWith(height: 17 / 13); // 2 mesures divergentes (SemiBold 13 retenu sur MWSans 15)
  static TextStyle get wineOrigin => regular(10, color: WsColor.postDescription); // « Bordeaux, France · Margaux AOC »
  static TextStyle get winePrice => bold(16, color: WsColor.badgeRed); // « 12 € » — rouge #C54B4C relevé sur le rendu
  static TextStyle get winePriceUnit => regular(10, color: WsColor.postDescription); // « / bouteille »
  static TextStyle get promoTitle => semiBold(15, color: WsColor.white); // sur le fond vert plein de la carte promo
  static TextStyle get promoValidity => regular(10, color: WsColor.estPromoValidity);
  static TextStyle get promoBadge => semiBold(10, color: WsColor.primaryFeed);
  static TextStyle get reviewName => bold(13, color: WsColor.navy); // « Marc D. »
  static TextStyle get reviewBody => postBody;

  // ---- Pro / établissement (p-093 / p-094 / p-096) : couleurs et familles issues des tokens existants.
  static TextStyle get proSegmentActive => semiBold(15, color: WsColor.white); // « Bar à vin »
  static TextStyle get proSegmentInactive => medium(15, color: WsColor.postDescription); // « Caviste »
  static TextStyle get proToggleTitle => semiBold(15, color: WsColor.primaryFeed); // « Établissement visible »
  static TextStyle get proToggleSubtitle => regular(12, color: WsColor.postDescription); // « Apparaît dans la recherche… »
  static TextStyle get proDayName => medium(15, color: WsColor.navy); // « Lundi »
  static TextStyle get proDayNameClosed => medium(15, color: WsColor.postDescription); // jour fermé : même style, grisé
  static TextStyle get proDayHours => regular(15, color: WsColor.postDescription); // « 18:00 – 00:00 »
  static TextStyle get proDayClosed => regular(15, color: WsColor.proClosed); // « Fermé »
  static TextStyle get proPreviewBanner => semiBold(15, color: WsColor.white); // « Aperçu — vue côté client »
  static TextStyle get proAddChip => estTag; // chip « + » : même style que les tags d'ambiance

  // ---- Événements — tailles relevées au pixel sur la maquette PNG (échelle 2,00 px/dp).
  // Les agents d'extraction divergeaient sur le chrome partagé ; les valeurs retenues sont
  // celles dont l'échelle a été validée sur la largeur de contenu (333,5 dp).
  static TextStyle get eventTitle => display(15, color: WsColor.navy); // carte : MWSans Bold 29 px ≈ 14,5 — arrondi à 15
  static TextStyle get eventMeta => regular(11, color: WsColor.postDescription); // « Le Barav, Paris 3ᵉ · 19h00 »
  static TextStyle get eventSeats => medium(11, color: WsColor.badgeRed); // « 8 places restantes »
  static TextStyle get eventVip => bold(11, color: WsColor.badgeGold); // « 50 pts VIP »
  static TextStyle get eventBadgeDay => display(17, color: WsColor.primaryFeed); // « 14 » de la pastille — vert, pas navy
  static TextStyle get eventBadgeMonth => semiBold(9, color: WsColor.navy50); // « JUIN »
  static TextStyle get eventCategoryTag => medium(10, color: WsColor.primaryFeed); // tag dans la carte
  static TextStyle get eventChipSelected => medium(11, color: WsColor.white); // chip de filtre sélectionné
  static TextStyle get searchHint => regular(13, color: WsColor.navy50);
  static TextStyle get searchValue => regular(13, color: WsColor.navy);
  static TextStyle get dateStripDay => display(17, color: WsColor.primaryFeed);
  static TextStyle get dateStripDaySelected => display(17, color: WsColor.white);
  static TextStyle get dateStripLabel => semiBold(9, color: WsColor.navy50);
  static TextStyle get dateStripLabelSelected => semiBold(9, color: WsColor.white70);
  static TextStyle get eventSection => display(16, color: WsColor.primaryFeed); // « À venir », « Passés »
  static TextStyle get evRowTitle => display(15, color: WsColor.navy);
  static TextStyle get evRowMeta => regular(12, color: WsColor.formSubtitle);
  // Fiche événement
  static TextStyle get eventPageTitle => display(20, color: WsColor.navy);
  static TextStyle get eventCategory => medium(13, color: WsColor.primaryFeed);
  static TextStyle get eventDetailMeta => regular(14, color: WsColor.postDescription);
  static TextStyle get eventDetailSeats => medium(14, color: WsColor.badgeRed);
  static TextStyle get eventDescription => regular(14, color: WsColor.postDescription).copyWith(height: 16 / 14);
  static TextStyle get eventReadMore => medium(14, color: WsColor.primaryFeed).copyWith(height: 16 / 14);
  static TextStyle get eventMemberLabel => medium(15, color: WsColor.navy); // « Réservé aux membres »
  static TextStyle get eventCta => semiBold(16, color: WsColor.white); // « Participer »
  static TextStyle get eventCtaPoints => semiBold(16, color: WsColor.star); // « · 50 pts VIP » du même libellé
  // Feuille « Filtrer »
  static TextStyle get filterTitle => display(22, color: WsColor.navy);
  static TextStyle get filterLabel => semiBold(14, color: WsColor.navy);
  static TextStyle get filterValue => regular(14, color: WsColor.navy65);
  static TextStyle get filterSwitch => semiBold(15, color: WsColor.navy);
  static TextStyle get filterDistance => semiBold(12, color: WsColor.primaryFeed); // « 5 km »
  static TextStyle get filterButton => bold(15, color: WsColor.white); // « Appliquer »
  static TextStyle get filterButtonSecondary => bold(15, color: WsColor.navy); // « Réinitialiser »
  // Modale de confirmation
  static TextStyle get confirmMessageVip => bold(13, color: WsColor.badgeGold); // « 50 points VIP »
  static TextStyle get confirmBalanceLabel => statLabel; // « Votre solde »
  static TextStyle get confirmBalanceValue => semiBold(13, color: WsColor.primaryFeed); // « 320 pts → 270 pts »
  // Modale de récompense (Figma 477:9768). Le montant est en ExtraBold dans la maquette ; seule la Bold est embarquée,
  // Flutter retient donc la Bold : écart assumé tant que MerriweatherSans-ExtraBold.ttf n'est pas ajoutée.
  static TextStyle get rewardTitle => display(17, color: WsColor.navy);
  static TextStyle get rewardTitleAccent => display(17, color: WsColor.primaryFeed);
  static TextStyle get rewardIntro => regular(13, color: WsColor.postDescription).copyWith(height: 20.15 / 13);
  static TextStyle get rewardAmount => display(36, color: WsColor.badgeGold, weight: FontWeight.w800).copyWith(height: 1);
  static TextStyle get rewardUnit => regular(13, color: WsColor.postDescription);
  static TextStyle get rewardBalanceLabel => regular(12, color: WsColor.postDescription).copyWith(height: 16 / 12);
  static TextStyle get rewardBalanceValue => bold(12, color: WsColor.primaryFeed).copyWith(height: 16 / 12);
  static TextStyle get rewardButton => semiBold(14, color: WsColor.white);
}
