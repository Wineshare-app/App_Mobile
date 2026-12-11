import 'package:core_kosmos/core_kosmos.dart';

abstract class WsDimens {
  static const double hPadding = 21; // marges latérales (frames 375, contenu 333)
  static const double buttonHeight = 54;
  /// Rayon du loader d'un bouton : LoaderClassique dessine un disque de diamètre 2 × rayon (24 dans un bouton de 54).
  static const double buttonLoaderRadius = 12;
  static const double radiusButton = 30; // boutons pilule
  static const double radiusCard = 16; // cartes / cellules
  static const double radiusChip = 100;
  static const double radiusField = 16; // champs de formulaire
  static const double radiusSheet = 24; // bottom sheets
  static const double chipHeight = 29.5;
  static const double tabBarHeight = 76;
  static const double avatarProfile = 92;

  // ---- Feed « Accueil »
  /// Largeur / hauteur de la photo recadrée à la publication : portrait 9:16 (format story). Le recadrage et l'aperçu du
  /// formulaire de publication l'utilisent — la photo stockée garde toujours ce cadrage.
  static const double postMediaAspect = 9 / 16;
  /// Hauteur maximale d'affichage du média dans une carte du fil : le 9:16 plein écran prend trop de place dans le scroll,
  /// donc la carte plafonne (`BoxFit.cover`, recadré visuellement) sans jamais dépasser cette hauteur, même en 9:16 naturel
  /// sur un écran étroit.
  static const double postMediaMaxHeight = 420;
  static const double postAvatar = 50;
  static const double postBadge = 15;
  static const double postPadding = 15; // en-tête du post
  static const double postBodyPadding = 18; // rangée d'actions + description
  static const double commentAvatar = 39;
  static const double star = 15;
  static const double starGap = 5; // étoiles espacées de 20 px centre à centre
  static const double fabSize = 40; // Figma 136:6433 : « + » flottant 40 x 40
  static const double fabTouch = 44; // zone tactile minimale du « + » flottant (dessin à fabSize)
  static const double fabGlyph = 24; // Figma : glyphe 12 dans un cadre de 24
  static const double headerAvatar = 34;
  static const double actionSheetWidth = 300;
  static const double actionSheetRadius = 34;
  static const double actionHeight = 48;
  static const double inputHeight = 48;
  static const double inputRadius = 14;
  static const double sheetTopRadius = 18; // barre de saisie et tab bar

  // ---- Publication dégustation
  static const double formRadius = 18; // cartes, champs, boutons de cette section
  static const double formPreviewHeight = 200;
  static const double formCardHeight = 72;
  static const double formCardPadding = 9;
  static const double formThumb = 54;
  static const double formThumbRadius = 14;
  static const double formFieldHeight = 50;
  static const double formTextAreaMin = 90;
  static const double publishButtonHeight = 54;
  static const double starLarge = 24;
  static const double starLargeGap = 8;
  static const double successIcon = 84;
  static const double shutter = 74;
  static const double shutterBorder = 4;
  static const double cameraButton = 44;
  static const double cameraThumbRadius = 12;
  static const double cameraChipRadius = 99;
  static const double cropperPanel = 125;

  // ---- Profil particulier
  static const double profileGap = 16; // top action → identité → CTAs → onglets
  static const double profileInnerGap = 12; // identité → stats → bio
  static const double profileIdentityGap = 16; // avatar ↔ colonne nom/ville
  static const double profileNameGap = 4; // nom ↔ ville, nom ↔ mini-badges
  static const double profileAvatar = 52;
  static const double miniBadge = 20;
  static const double miniBadgeIcon = 10;
  static const double miniBadgeOverlap = 8;
  static const double miniBadgeRadius = 10; // 12 sur le 1er dans Figma = coquille
  static const double statGap = 8;
  static const double statPadding = 8;
  static const double statInnerGap = 4;
  static const double bioPadding = 12;
  static const double ctaHeight = 37; // padding 8 + texte 14 (≈ 21) + 8
  static const double ctaGap = 8;
  static const double profileRadius = 18; // stats, bio, CTAs, cartes, sheet
  static const double tabPadding = 8; // vertical
  static const double tabActiveLine = 2;
  static const double tabInactiveLine = 1;
  static const double gridGap = 1;
  static const double gridAspect = 110.33 / 114.33; // cellule Figma 110.33 × 114.33
  static const double playOverlay = 38;
  static const double condensedTopPadding = 12; // 477:4751 (row 52 dans un bloc de 76)
  static const double condensedHeight = 76; // hauteur du header condensé (avatar 52 + 2 × 12)
  static const double topRowHeight = 30; // « Profil » (477:4296)
  static const double profileActionSlot = 40; // cible tactile du ⋯ (icône 24 visuelle centrée dedans, I4)
  static const double tastingPadding = 12; // 477:4462
  static const double tastingGap = 8; // entre cartes
  static const double tastingStar = 12; // étoiles « 3/5 »
  static const double tastingStarGap = 3;
  static const double badgeCardPadding = 16; // 477:4540 : pastille à (16,16)
  static const double badgeCardGap = 8; // entre cartes (477:4538 : 80 + 8)
  static const double badgeDot = 48;
  static const double badgeDotIcon = 24;
  static const double badgeTextGap = 16; // pastille ↔ textes (80 − 16 − 48)
  static const double progressBar = 8; // 477:4557
  static const double progressBarSheet = 12; // 477:4722
  static const double progressGap = 8; // barre ↔ « 43/200 XP »
  static const double levelDot = 20; // 477:4729
  static const double levelDotIcon = 10;
  static const double levelRow = 76; // 477:4729
  static const double sheetPadding = 30; // 477:4702 (x = 30)
  static const double sheetSectionGap = 14; // sheet : grabber → badge, blocs
  static const double sheetBadgeGap = 8; // badge → titre → niveau → description

  // ---- Fiche établissement U4.5 (Figma 477:8714 ouverte / 477:9005 fermée / 477:9192 contact)
  // Géométrie relevée sur les métadonnées des frames (x/y/w/h) : valeurs mesurées, pas inférées.
  static const double heroHeight = 260; // 477:8716
  static const double estAppBar = 63; // 477:9023 — en-tête condensé sous la status bar
  static const double estSectionGap = 16; // entre blocs (identité → description → promo → vins → avis)
  static const double estBlockGap = 8; // titre de section → contenu, et entre cartes
  static const double estHeaderStar = 12; // 477:8749 — étoiles de l'en-tête ouvert
  static const double estHeaderStarGap = 4; // pas de 16 px centre à centre − 12
  static const double estAppBarStar = 8; // 477:9047 — étoiles de l'en-tête condensé
  static const double estAppBarStarGap = 4; // pas de 12 − 8
  static const double estMetaIcon = 12; // 477:8756 horloge / 477:8767 localisation
  static const double estMetaGap = 6; // icône ↔ texte (477:8764 à x=18 après une icône de 12)
  static const double estTagGap = 12; // 477:8772 → 477:8774 (90 − 78)
  static const double estTagRunGap = 8; // 2e rangée à y=37.5 après 29.5
  static const double estHeroButton = 40; // Ø des boutons ronds posés sur l'image (retour, partage, ⋯)
  static const double estHeroButtonInset = 12; // marge du 1er et du dernier bouton
  static const double estHeroButtonGap = 8; // entre partage et ⋯
  static const double estPartnerBadgeHeight = 23; // badge « Partenaire » (88 × 23 à x=16, y=222)
  static const double estPartnerBadgeInset = 16; // x du badge dans l'image (≠ hPadding 21)
  static const double estChipPadding = 12; // padding horizontal des tags d'ambiance
  static const double wineRow = 116; // 477:8803 « Cards / Wine »
  static const double wineThumbWidth = 80; // vignette produit : 80 de large…
  static const double wineThumb = 92; // …× 92 de haut (pas carrée) ; 12 + 92 + 12 = 116
  static const double winePadding = 12; // padding interne de la carte vin
  static const double wineTextGap = 16; // vignette ↔ colonne de texte
  static const double reviewCard = 96; // 477:8817 / 477:9084
  static const double reviewPadding = 12; // 1 (bordure) + 12 + 32 + 6 + 32 + 12 + 1 = 96 (les métadonnées donnent 13, bordure comprise)
  static const double reviewAvatar = 32; // 477:8820
  static const double reviewNameGap = 8; // avatar ↔ nom (x=40 après 32)
  static const double reviewStar = 10; // 477:8827
  static const double reviewStarGap = 4; // pas de 14 − 10
  static const double reviewBodyGap = 6; // rangée d'en-tête ↔ texte de l'avis (13 + 32 + 6 + 32 + 13 = 96)
  static const double promoCard = 68; // 477:8782
  static const double promoPadding = 16; // 477:8785 à x=16
  static const double promoPaddingV = 12; // 477:8785 à y=12
  static const double promoBadgeHeight = 21; // 477:8794
  static const double promoBadgePadding = 8; // 477:8795 à x=8
  static const double estSecondaryButton = 32; // 477:8806 « Voir les 27 vins »
  static const double estBottomBar = 90; // 477:8843 — bandeau « Contacter »
  static const double estBottomBarPaddingTop = 14; // haut du bandeau → bouton (bas = 22, safe area comprise)
  static const double contactButtonGap = 10; // 477:9206 → 477:9208 (145 − 135)

  // ---- Pro / établissement (p-093 / p-094 / p-096).
  // Réutilisés tels quels : radiusChip (100) pour la pilule du segmenté et la chip « + »,
  // formRadius (18) pour les vignettes photo, la case pointillée et la case logo,
  // estChipPadding (12) / estTagGap (12) / estTagRunGap (8) pour les tags, hPadding (21) pour les marges.
  static const double proSegmentHeight = 54; // hauteur de la piste du segmenté
  static const double proSegmentInset = 4; // marge du segment actif dans la piste
  static const double proPhotoThumb = 96; // côté de la vignette photo ET de la case pointillée
  static const double proPhotoGutter = 12; // gouttière entre deux vignettes
  static const double proDashLength = 6; // longueur d'un tiret
  static const double proDashGap = 5; // vide entre deux tirets (pas = proDashLength + proDashGap)
  static const double proDashWidth = 1; // épaisseur du trait pointillé
  static const double proLogoBox = 96; // côté de la case logo
  static const double proHourRow = 50; // hauteur d'une ligne d'horaire (p-094)
  static const double proPreviewBanner = 44; // hauteur du bandeau vert d'aperçu (p-096)
  static const double proHeaderIcon = 24; // histogramme et œil de l'en-tête (p-093)

  // ---- Événements — cotes relevées au pixel sur la maquette PNG (échelle 2,00 px/dp,
  // validée : le contenu fait 333,5 = 375 − 2 × 21, donc hPadding 21 est confirmé).
  static const double evSectionGap = 14; // écart entre blocs de la page (mesuré 13,25 à 13,65)
  static const double evChipGap = 8; // entre deux chips de catégorie
  static const double searchField = 50; // hauteur du champ de recherche
  static const double searchFieldRadius = 18; // = formRadius (arc R = 36 px)
  static const double searchIcon = 20; // encre de la loupe
  static const double searchIconPadding = 18; // bord du champ → loupe
  static const double searchTextGap = 10; // loupe → texte
  static const double searchFilterButton = 24; // boîte de l'icône de filtres, sans fond, calée sur la marge droite
  static const double searchFilterGap = 6; // champ → icône de filtres
  static const double searchClear = 14; // pastille d'effacement quand le champ est rempli
  static const double dateStrip = 48; // hauteur de la bande de dates
  static const double dateStripRadius = 18;
  static const double dateStripPadding = 5.5; // padding horizontal de la bande
  static const double dateStripItem = 46; // pas entre deux colonnes (mesuré 46,1)
  static const double dateStripPill = 39; // pastille du jour sélectionné
  static const double dateStripTileRadius = 12;
  static const double dateStripTileGap = 4; // chiffre → abréviation
  static const double eventCardImage = 152; // bandeau image de la carte
  static const double eventCardPadding = 12;
  static const double eventCardPaddingBottom = 5; // le bas du corps est plus serré que le haut (mesuré 4,25)
  static const double eventCardRowGap = 6;
  static const double eventCardGap = 13; // entre deux cartes
  static const double eventBadgeInset = 11; // pastille de date et badge Partenaire sur l'image
  static const double eventDateBadge = 39; // pastille « 14 / JUIN » : 39 de large…
  static const double eventDateBadgeHeight = 40; // …× 40 de haut
  static const double eventDateBadgeRadius = 12;
  static const double eventDateBadgeGap = 5; // « 14 » → « JUIN »
  static const double eventCategoryTag = 23; // tag de catégorie DANS la carte (≠ chipHeight 29,5 des filtres)
  static const double eventVipPill = 24; // pastille « 50 pts VIP »
  static const double eventVipPillPadding = 10;
  // Lignes de « Mes réservations »
  static const double evRow = 106; // hauteur plancher : 8 + 90 + 8
  static const double evRowPadding = 8;
  static const double evRowThumb = 90; // vignette carrée
  static const double evRowTextGap = 12; // vignette → texte
  static const double evRowGap = 12; // entre deux lignes
  static const double evRowTitleGap = 6; // titre → 1re méta
  static const double evRowMetaGap = 4; // entre les deux métas
  static const double evRowTagGap = 8; // méta → pastille de catégorie
  static const double evTagHeight = 20; // pastille de catégorie d'une ligne
  // Fiche événement
  static const double eventMetaIcon = 16;
  static const double eventMetaIconGap = 8;
  static const double eventMetaRowGap = 8;
  static const double eventTagGap = 8; // titre → tag
  static const double eventMetaTopGap = 20; // tag → 1re rangée d'info
  static const double eventMapHeight = 121;
  static const double eventMemberBanner = 50; // bandeau « Réservé aux membres »
  static const double eventMemberPadding = 16;
  static const double eventMemberIcon = 20;
  static const double eventMemberIconGap = 12;
  // Feuille « Filtrer »
  static const double filterSheetRadius = 38; // rayon des coins hauts (R ≈ 78 px)
  static const double filterFieldHeight = 54;
  static const double filterSwitchRow = 42; // pas vertical d'une rangée d'interrupteur
  static const double filterSliderTrack = 16.5;
  static const double filterSliderThumb = 28;
  static const double filterSectionGap = 19;
  static const double filterLabelGap = 9;
  static const double filterButtonHeight = 57;
  static const double filterButtonRadius = 21;
  static const double filterButtonGap = 5;
  // Modale « Confirmer votre participation ? »
  static const double dialogDotIcon = 26;
  static const double dialogExtraHeight = 42; // encart de solde
  static const double dialogExtraPadding = 12;
  // Modale de récompense (Figma 477:9768)
  static const double rewardCardWidth = 320;
  static const double rewardCardRadius = 24;
  static const double rewardIconCircle = 56;
  static const double rewardGiftIcon = 28;
  static const double rewardCrownIcon = 32;
  static const double rewardBalancePadding = 13; // 13 + 16 de ligne + 13 = 42 = dialogExtraHeight

  // ---- Notifications internes (p-010 liste, p-011 suppression par glissement, p-013 cloche) — cotes relevées à 2× (en pt).
  static const double notifHPadding = 28;
  static const double notifRowVertical = 14;
  static const double notifAvatar = 40;
  static const double notifAvatarGap = 16;
  static const double notifTimeGap = 8;
  static const double notifTextGap = 2;
  static const double notifBlockGap = 12; // phrase → bulle d'extrait, ou → boutons
  static const double notifChevron = 20;
  static const double notifBubbleRadius = 20;
  static const double notifBubbleHPadding = 16;
  static const double notifBubbleVPadding = 12;
  static const double notifHeaderInset = 7; // p-010 aligne le titre sur les cartes (x = 28) ; `WsPageHeader` le pose à hPadding (21)
  static const double notifTrashSize = 42;
  static const double notifTrashRadius = 12;
  static const double notifTrashIcon = 22;
  // Pastille de la cloche (p-013 n'en dessine pas : rond rouge et nombre blanc, cf. spec)
  static const double notifBadge = 16;
  static const double notifBadgePadding = 4; // horizontal, pour que « 9+ » ne touche pas le bord
  static const double notifBadgeOffset = 6; // débord de la pastille hors de la cloche
}
