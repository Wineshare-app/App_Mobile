"use client";

import { createContext, type ReactNode, useContext, useEffect, useState } from "react";
import {
  type User,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signInWithPopup,
  signOut as firebaseSignOut,
} from "firebase/auth";
import { auth, isFirebaseConfigMissing } from "@/lib/firebase/client";
import { isAdminClaims } from "@/lib/admin";

interface AuthState {
  /** `undefined` : jeton pas encore relu. `null` : personne de connecté. */
  user: User | null | undefined;
  /** Seul `admin === true` ouvre le back-office ; la vraie barrière reste les règles Firestore/Storage. */
  isAdmin: boolean;
  signInWithGoogle: () => Promise<void>;
  signInWithPassword: (email: string, password: string) => Promise<void>;
  signOut: () => Promise<void>;
}

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null | undefined>(undefined);
  const [isAdmin, setIsAdmin] = useState(false);
  const configMissing = isFirebaseConfigMissing();

  useEffect(() => {
    // `.env.local` pas encore renseigné : jamais d'appel à Firebase (sinon `auth/invalid-api-key` dès le chargement).
    if (configMissing) return;
    return onAuthStateChanged(auth(), async (next) => {
      if (!next) {
        setUser(null);
        setIsAdmin(false);
        return;
      }
      // Le claim est relu à chaque connexion (`true` force le rafraîchissement du jeton) : un claim posé à l'instant est pris en compte.
      const token = await next.getIdTokenResult(true);
      setIsAdmin(isAdminClaims(token.claims));
      setUser(next);
    });
  }, [configMissing]);

  const value: AuthState = {
    user,
    isAdmin,
    signInWithGoogle: async () => {
      await signInWithPopup(auth(), new GoogleAuthProvider());
    },
    signInWithPassword: async (email, password) => {
      await signInWithEmailAndPassword(auth(), email, password);
    },
    signOut: async () => {
      await firebaseSignOut(auth());
    },
  };

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthState {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth doit être utilisé sous AuthProvider.");
  return ctx;
}
