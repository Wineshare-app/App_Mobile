// Recherche Algolia.
//
// Valeurs injectées au lancement, jamais écrites dans le dépôt :
//   --dart-define=ALGOLIA_APP_ID=…  --dart-define=ALGOLIA_SEARCH_KEY=…
// La clé fournie doit être une clé « Search-Only API Key » limitée aux trois index ;
// la clé d'administration n'a rien à faire dans l'app. L'une des deux vide : recherche en mémoire actuelle.

const String kAlgoliaAppId = String.fromEnvironment('ALGOLIA_APP_ID');
const String kAlgoliaSearchKey = String.fromEnvironment('ALGOLIA_SEARCH_KEY');
