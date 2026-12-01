import 'package:flutter/material.dart';

/// Couleurs WineShare. Source : Figma 963SqXq431SY6dy2anVPFt (variables).
abstract class WsColor {
  static const Color primary = Color(0xFF4F6B2B); // Figma (audit 18/08) : accent vert light
  static const Color primaryDark = Color(0xFF37491E); // titres verts, item tab bar actif
  static const Color primaryLight = Color(0xFFE1EAD4); // fond chips inactifs / badge catégorie
  static const Color background = Color(0xFFFBF7EC); // crème / ivoire des écrans
  static const Color surface = Color(0xFFFFFFFF); // blanc des cartes et champs
  static const Color surfaceMuted = Color(0xFFF4F1EA); // gris clair des cellules paramètres
  static const Color text = Color(0xFF1C2438); // bleu nuit
  static const Color textSecondary = Color(0xFF6E7380); // gris des sous-titres
  static const Color textMuted = Color(0xFFAEB2BB); // placeholders
  static const Color border = Color(0xFFE3E1DC); // remplacer par la variable Figma
  static const Color vip = Color(0xFFE3B23C); // jaune / or
  static const Color vipLight = Color(0xFFFBEFCB); // remplacer par la variable Figma
  static const Color danger = Color(0xFFE0584A); // rouge erreurs, rareté, destructif
  static const Color dangerLight = Color(0xFFFBDFDC); // fond rose « Supprimer mon compte »
  static const Color info = Color(0xFF3E7BFA); // bleu bandeau info
  static const Color infoLight = Color(0xFFDCE9FE); // remplacer par la variable Figma
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color overlay = Color(0x80000000);

  // ---- Feed « Accueil » — get_design_context Figma 477:5284 / 477:5283 / 477:5118 / 477:5266 + SVG exportés (2026-09-15)
  static const Color primaryFeed = Color(0xFF476525); // titre « Accueil », FAB, onglet actif — ≠ primary #4F6B2B (audit 18/08) : T1-bis tranchera
  static const Color navy = Color(0xFF02132B); // variable Figma « CTA & Titres »
  static const Color heroButtonFill = Color(0xEBFFFFFF); // Figma : blanc 92 % (pastilles retour / partage / ⋯ sur l'image)
  static const Color heroButtonShadow = Color(0x2E000000); // Figma : noir 18 %, ombre 0 / 2, flou 8
  static const Color navy65 = Color(0xA602132B); // rgba(2,19,43,.65) — ville sous le nom
  static const Color navy50 = Color(0x8002132B); // rgba(2,19,43,.5) — compteurs, horodatages, placeholder
  static const Color linkBlue = Color(0xFF248AFF); // nom d'établissement, @mention
  static const Color postDescription = Color(0xFF5A6575);
  static const Color postSurface = Color(0x0802132B); // rgba(2,19,43,.03) — fond carte post et champ commentaire
  static const Color feedBackground = Color(0xFFFFFEF7);
  static const Color star = Color(0xFFFFE436); // SVG 477:5283
  static const Color starEmpty = Color(0x59FFE436); // même SVG, opacity .35
  static const Color badgeGold = Color(0xFFD9A406); // pastille verre sur l'avatar (SVG Ellipse 55)
  static const Color badgeStroke = Color(0xFFF7F8F8);
  static const Color playBg = Color(0xBFFFFFFF); // rgba(255,255,255,.75) — bouton play
  static const Color actionSheetBg = Color(0xFFF5F5F5); // 477:5118
  static const Color actionButtonBg = Color(0x29787880); // rgba(120,120,128,.16)
  static const Color actionDestructive = Color(0xFFFF383C);
  static const Color inputBorder = Color(0x2B02132B); // rgba(2,19,43,.17) — 477:5266

  // ---- Publication dégustation — get_design_context Figma 477:6087 / 477:6047 / 477:6084 / 477:6179 / 477:5995 / 477:9449 (2026-09-16)
  static const Color formCardBg = Color(0x0802132B); // rgba(2,19,43,.03) — carte établissement « aucun », carte de notation
  static const Color formCardBorder = Color(0x3302132B); // rgba(2,19,43,.2)
  static const Color formCardSelectedBg = Color(0x0F476525); // rgba(71,101,37,.06) — établissement détecté/choisi (bordure primaryFeed)
  static const Color formSubtitle = Color(0xFF5A6575); // « Détecté à proximité · 40 m », message de succès
  static const Color hintText = Color(0xFF757575); // placeholders des champs du formulaire
  static const Color secondaryButtonBorder = Color(0x4002132B); // rgba(2,19,43,.25) — « Plus tard »
  static const Color cameraBgTop = Color(0xFF2A2A26); // dégradé caméra 143° 8 % → 91 %
  static const Color cameraBgBottom = Color(0xFF14110C);
  static const Color cameraChip = Color(0x80494949); // rgba(73,73,73,.5) + blur 10 — pastille PHOTO active, bulle d'aide
  static const Color cameraFlip = Color(0x2EFFFFFF); // rgba(255,255,255,.18) — bouton retourner
  static const Color shutterRing = Color(0x66FFFFFF); // rgba(255,255,255,.4) — anneau de l'obturateur
  static const Color recording = Color(0xFFFF383C); // disque vidéo en cours = actionDestructive (même rouge, pas de source Figma dédiée)
  static const Color cropperPanel = Color(0x24FFFFFF); // rgba(255,255,255,.14) — bandeau outils du cropper
  static const Color cropperMuted = Color(0xFF8F8F8F); // outils inactifs
  static const Color cropperFrame = Color(0x99FFFFFF); // cadre blanc 60 %
  static const Color bottomBarShadow = Color(0x1402132B); // rgba(2,19,43,.08) — ombre 0 -4 12 du bandeau « Publier »

  // ---- Profil particulier
  static const Color tabInactive = Color(0x80000000); // rgba(0,0,0,.5) — onglet inactif, texte + trait (477:1212)
  static const Color badgeGreen = Color(0xFF4BC55F); // niveau Débutant (477:4314)
  static const Color badgeRed = Color(0xFFC54B4C); // niveau Confirmé (477:4324) ; badgeGold = niveau Expert (477:4332)
  static const Color levelMaster = Color(0xFF9DBBEB); // pastille « Maître » bleu pâle (477:4729)
  static const Color levelLegend = Color(0xFFD9CDB5); // pastille « Légende » beige (477:4729)
  static const Color badgeIdle = Color(0xFFC9CED6); // badge non commencé (aucune frame)
  static const Color progressTrack = Color(0x1A02132B); // piste de la barre de progression (477:4557)
  static const Color progressCardBg = Color(0xFFFEF9E6); // fond carte « Progression vers » (477:4719)
  static const Color levelLocked = Color(0x8002132B); // texte d'un niveau verrouillé (477:4729)
  static const Color sheetScrim = Color(0x66000000); // voile derrière la bottom sheet (477:4700)

  // ---- Fiche établissement U4.5 (477:8714 / 477:9005) : couleurs déduites du système existant
  // Relevées au pixel sur les rendus PNG des frames (get_screenshot) — mesurées, pas inférées.
  static const Color estChipBg = Color(0xFFEFF1E6); // tags d'ambiance (477:8771) ; primaryLight #E1EAD4 est trop saturé
  static const Color estSecondaryBorder = Color(0xFFB1B5B8); // bordure du bouton « Voir les 27 vins » (477:8806)
  static const Color estPromoValidity = Color(0xFFFFC8C8); // rose pâle de la validité + son icône sur le fond vert de la promo (477:8793)
  static const Color estPromoBadgeBg = Color(0xFFD0D8C8); // pastille de la carte promo (477:8794)

  // ---- Pro / établissement (p-093 à p-096) : alias des tokens existants. Réutilisés sans alias : primaryFeed
  // (icônes œil/histogramme de l'en-tête, titres verts), estChipBg + estTag pour les tags et la chip « + ».
  static const Color proSegmentTrack = formCardBg; // piste du segmenté « Bar à vin / Caviste » = fond des cartes de formulaire
  static const Color proSegmentActive = primaryFeed; // segment sélectionné (plein vert)
  static const Color proToggleOn = primaryFeed; // toggle « Établissement visible » actif (p-094)
  static const Color proToggleOff = border; // piste inactive : aucun état off n'est dessiné
  static const Color proDashedBorder = inputBorder; // contour pointillé de la case « + » photo
  static const Color proLogoBoxBg = surfaceMuted; // fond de la case logo
  static const Color proHourDivider = inputBorder; // filet entre deux jours (p-094)
  static const Color proClosed = actionDestructive; // rouge « Fermé » (p-094) ; danger #E0584A est l'autre candidat
  static const Color proPreviewBanner = primaryFeed; // bandeau « Aperçu — vue côté client » (p-096)

  // ---- Événements — relevés au pixel sur la maquette PNG.
  static const Color evChipBg = Color(0x14476525); // chips de catégorie inactifs : primaryFeed à 8 % (translucide, ≠ estChipBg opaque)
  static const Color evCardBorder = Color(0x1A02132B); // bordure 1 dp de la carte d'événement : navy 10 %, deux fois plus clair que formCardBorder
  static const Color evVipPillBg = Color(0x26FFE436); // fond de la pastille « 50 pts VIP » : star à 15 %
  static const Color white70 = Color(0xB3FFFFFF); // « LUN » sur la pastille de jour sélectionnée
  static const Color eventMemberBg = Color(0xFFFFFBE4); // bandeau « Réservé aux membres » ; vipLight est trop saturé
  static const Color eventMemberBorder = Color(0xFFF5E4AC); // sa bordure 1 dp
  static const Color evSwitchOn = linkBlue; // interrupteurs de la feuille de filtres : BLEU SYSTÈME dans la maquette, pas le vert de marque — à trancher avec le designer
  static const Color evSheetScrim = Color(0x3B000000); // voile derrière la feuille de filtres : noir 23 % (mesuré)
  static const Color evSliderTrack = Color(0xFFFFFFFF); // portion non remplie du curseur « Distance max »

  // ---- Modale de récompense (Figma 477:9768 / 477:9800)
  static const Color rewardOverlay = Color(0x7302132B); // voile : navy 45 %
  static const Color rewardIconBg = Color(0x1FFFE436); // pastille du cadeau : star à 12 %
  static const Color rewardCardShadow = Color(0x0F02132B); // ombre douce sous le halo doré : navy 6 %
}
