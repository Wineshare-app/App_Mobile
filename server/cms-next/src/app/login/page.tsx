"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { useAuth } from "@/lib/auth/AuthProvider";
import { Button } from "@/components/ui/Button";
import { Field, Input } from "@/components/ui/Field";
import { Alert } from "@/components/ui/Feedback";
import { isFirebaseConfigMissing } from "@/lib/firebase/client";
import { MissingFirebaseConfig } from "@/components/MissingFirebaseConfig";

/** Message d'erreur Firebase Auth en français, pour les cas courants d'une connexion e-mail/mot de passe. */
function authErrorMessage(error: unknown): string {
  const code = (error as { code?: string } | null)?.code ?? "";
  if (code === "auth/invalid-credential" || code === "auth/wrong-password" || code === "auth/user-not-found") return "E-mail ou mot de passe incorrect.";
  if (code === "auth/too-many-requests") return "Trop de tentatives : réessayez dans quelques minutes.";
  if (code === "auth/popup-closed-by-user") return "Connexion annulée.";
  return "La connexion a échoué. Réessayez.";
}

export default function LoginPage() {
  if (isFirebaseConfigMissing()) return <MissingFirebaseConfig />;
  return <LoginForm />;
}

function LoginForm() {
  const { signInWithGoogle, signInWithPassword } = useAuth();
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const withBusy = async (action: () => Promise<void>) => {
    setBusy(true);
    setError(null);
    try {
      await action();
      router.replace("/");
    } catch (e) {
      setError(authErrorMessage(e));
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-background p-4">
      <div className="w-full max-w-sm rounded-sheet border border-border bg-surface p-8">
        <h1 className="font-display text-2xl font-bold text-primary-dark">WineShare</h1>
        <p className="mt-1 text-sm text-text-secondary">Back-office — réservé aux administrateurs.</p>

        <Button className="mt-6 w-full" variant="secondary" loading={busy} onClick={() => withBusy(signInWithGoogle)}>
          Continuer avec Google
        </Button>

        <div className="my-5 flex items-center gap-3 text-xs text-text-muted">
          <div className="h-px flex-1 bg-border" />
          ou
          <div className="h-px flex-1 bg-border" />
        </div>

        <form
          className="flex flex-col gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            withBusy(() => signInWithPassword(email, password));
          }}
        >
          <Field label="E-mail">
            <Input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} disabled={busy} />
          </Field>
          <Field label="Mot de passe">
            <Input type="password" required value={password} onChange={(e) => setPassword(e.target.value)} disabled={busy} />
          </Field>
          {error && <Alert tone="error">{error}</Alert>}
          <Button type="submit" loading={busy} className="w-full">
            Se connecter
          </Button>
        </form>
      </div>
    </div>
  );
}
