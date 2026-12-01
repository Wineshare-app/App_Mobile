/**
 * Configuration de l'application WEB Firebase du projet wineshare-448aa (publique par nature, elle part dans le navigateur).
 * Renseignée par `cms/.env` (copie de `.env.example`) : `firebase apps:sdkconfig WEB <appId> --project wineshare-448aa`.
 * Les clés des apps Android et iOS ne conviennent pas : elles sont restreintes à leur application.
 */
const env = import.meta.env;

export const firebaseConfig: Record<string, string> = {
    apiKey: env.VITE_FIREBASE_API_KEY ?? "",
    authDomain: env.VITE_FIREBASE_AUTH_DOMAIN ?? "",
    projectId: env.VITE_FIREBASE_PROJECT_ID ?? "",
    storageBucket: env.VITE_FIREBASE_STORAGE_BUCKET ?? "",
    messagingSenderId: env.VITE_FIREBASE_MESSAGING_SENDER_ID ?? "",
    appId: env.VITE_FIREBASE_APP_ID ?? ""
};
