"use client";

/**
 * Application WEB Firebase du projet wineshare-448aa (publique par nature, elle part dans le navigateur).
 * Renseignée par `.env.local` (copie de `.env.local.example`) : la même app web que l'ancien CMS (Vite),
 * récupérable avec `firebase apps:sdkconfig WEB <appId> --project wineshare-448aa`.
 */
import { type FirebaseApp, getApps, initializeApp } from "firebase/app";
import { connectAuthEmulator, getAuth } from "firebase/auth";
import { connectFirestoreEmulator, getFirestore } from "firebase/firestore";
import { connectStorageEmulator, getStorage } from "firebase/storage";

const firebaseConfig = {
  apiKey: process.env.NEXT_PUBLIC_FIREBASE_API_KEY ?? "",
  authDomain: process.env.NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN ?? "",
  projectId: process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID ?? "",
  storageBucket: process.env.NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET ?? "",
  messagingSenderId: process.env.NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID ?? "",
  appId: process.env.NEXT_PUBLIC_FIREBASE_APP_ID ?? "",
};

/** `true` tant que `.env.local` n'est pas renseigné (sinon la page resterait blanche, la raison n'étant que dans la console). */
export const isFirebaseConfigMissing = (): boolean =>
  !firebaseConfig.apiKey || !firebaseConfig.projectId || !firebaseConfig.appId;

const USE_EMULATORS = process.env.NEXT_PUBLIC_USE_EMULATORS === "true";

let app: FirebaseApp | null = null;
let emulatorsConnected = false;

/** Instance unique côté navigateur (le SDK Firebase n'aime pas être initialisé deux fois lors d'un rechargement de module). */
export function firebaseApp(): FirebaseApp {
  if (app) return app;
  app = getApps()[0] ?? initializeApp(firebaseConfig);
  if (USE_EMULATORS && !emulatorsConnected) {
    emulatorsConnected = true;
    connectAuthEmulator(getAuth(app), "http://127.0.0.1:9099", { disableWarnings: true });
    connectFirestoreEmulator(getFirestore(app), "127.0.0.1", 8080);
    connectStorageEmulator(getStorage(app), "127.0.0.1", 9199);
  }
  return app;
}

export const auth = () => getAuth(firebaseApp());
export const db = () => getFirestore(firebaseApp());
export const storage = () => getStorage(firebaseApp());
