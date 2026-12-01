// Configuration du site public WineShare.
const config = {
  appName: "WineShare",

  // Liens des boutons de téléchargement de la page d'accueil. Un bouton dont le lien est vide n'est pas affiché.
  googleplayURL: "",
  appstoreURL: "",

  // Clé de site reCAPTCHA (publique) des formulaires.
  captcha_key: "6LccDaktAAAAAMwzB02Z31HxSoGSXZ9-36iWA5F_",

  // Points d'entrée servis par les rewrites Hosting (firebase.json) vers les Cloud Functions du projet,
  // en chemins relatifs : même origine que le site.
  googleCloudUrl: "/api/contact",
  deleteAccountURL: "/api/delete-account",
  confirmDeletionAccountUrl: "/api/confirm-delete",
};
