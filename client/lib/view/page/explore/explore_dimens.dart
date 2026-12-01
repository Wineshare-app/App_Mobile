/// Cotes d'Explorer et des Promotions propres à cet écran, relevées sur les PNG à 2× (en pt).
abstract class ExploreDimens {
  // Carrousels de la découverte (p-040)
  static const double carouselCard = 154;
  static const double carouselImage = 96;
  static const double carouselGap = 8;
  static const double tastingCardHeight = 172;
  static const double placeCardHeight = 261;
  static const double placeThumb = 64;
  static const double placeThumbGap = 4;

  // Bannière « Nos promotions du moment »
  static const double bannerImage = 80;
  static const double bannerPadding = 16;
  static const double bannerPaddingV = 12;
  static const double bannerChevron = 22;

  // Résultats (p-042 / p-043, maquettes « Etablissement recherche » 333 × 120)
  static const double resultThumb = 96;
  static const double resultTextGap = 12;
  static const double resultName = 14;
  static const double resultRowGap = 4;
  /// Part maximale de la rangée laissée au 1er tag ; le 2e prend le reste.
  static const double firstTagShare = .6;
  static const double footerIcon = 12;
  static const double footerGap = 6;

  // Bascule Liste / Carte
  static const double toggleHeight = 38;
  static const double toggleSegment = 88;
  static const double toggleInset = 3;
  static const double toggleIcon = 16;
  static const double toggleIconGap = 6;

  // Carte (p-044)
  static const double pinWidth = 40;
  static const double pinHeight = 48;
  static const double mapBoundsPadding = 60;
  static const double mapCardInset = 12;
  /// Marge entre la carte du bas et le logo Google, qui doit rester visible.
  static const double mapLogoGap = 8;

  // Promotions (p-045 / p-046)
  static const double promoImage = 140;
  static const double redPill = 26;
  static const double redPillPadding = 12;
  static const double redPillInset = 12;
}
