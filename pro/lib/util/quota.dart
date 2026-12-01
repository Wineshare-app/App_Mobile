/// Limite gratuite (décision user du 22/09) : 3 évènements ET 3 promotions, comptés sur TOUS les
/// documents du compte (passés et expirés compris). Un compte Premium (`isPremiumProvider`) n'a aucune limite.
const int kFreeQuota = 3;

/// Carte des vins : affichage limité aux 5 premiers vins côté client pour un établissement non Premium
/// (bandeau « Affichage limité à 5 vins »). La SAISIE reste illimitée (CDC p.15), et un établissement
/// Premium n'a aucune limite. Même valeur, dupliquée, dans WineShare-client (fiche établissement).
const int kFreeWineDisplay = 5;

/// Galerie de la fiche (champ `images`) : un compte gratuit n'a droit qu'à 1 photo, un compte Premium n'a aucune limite.
/// Le logo (`logoUrl`) et la photo de profil ne comptent pas. Les photos déjà en ligne ne sont jamais retirées d'office.
const int kFreeGalleryPhotos = 1;
