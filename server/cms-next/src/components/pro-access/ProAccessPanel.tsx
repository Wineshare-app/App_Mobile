"use client";

import { useEffect, useState } from "react";
import { getApp } from "firebase/app";
import { getFunctions, httpsCallable } from "firebase/functions";
import { firebaseApp } from "@/lib/firebase/client";
import { isPlausibleEmail, proAccessErrorMessage, proAccessStatus } from "@/lib/pro_access";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Field, Input } from "@/components/ui/Field";
import { Button } from "@/components/ui/Button";
import { Alert } from "@/components/ui/Feedback";

/** Les fonctions du projet sont déployées en europe-west9 : sans la région, l'appel part vers us-central1 et échoue. */
const createProAccount = () =>
  httpsCallable<{ email?: string; establishmentId: string; reset?: boolean }, { uid: string; email: string; emailSent: boolean }>(
    getFunctions(getApp(firebaseApp().name), "europe-west9"),
    "createProAccount",
  );

/** Panneau « Accès du professionnel » : crée le compte du pro pour cette fiche, ou renvoie l'invitation. */
export function ProAccessPanel({ establishmentId, hasOwner: initialHasOwner }: { establishmentId: string; hasOwner: boolean }) {
  const [email, setEmail] = useState("");
  const [busy, setBusy] = useState(false);
  const [status, setStatus] = useState<ReturnType<typeof proAccessStatus> | null>(null);
  const [failure, setFailure] = useState<string | null>(null);

  useEffect(() => {
    setEmail("");
    setStatus(null);
    setFailure(null);
  }, [establishmentId]);

  const hasOwner = initialHasOwner || status !== null;

  const run = async (data: { email?: string; reset?: boolean }) => {
    setBusy(true);
    setFailure(null);
    try {
      const { data: result } = await createProAccount()({ ...data, establishmentId });
      if (typeof result.emailSent !== "boolean" || typeof result.email !== "string") {
        setFailure("Réponse inattendue du serveur : rechargez la page, puis vérifiez l'état de la fiche avant de recommencer.");
        return;
      }
      setStatus(proAccessStatus(result.email, result.emailSent, data.reset === true));
    } catch (error) {
      setFailure(proAccessErrorMessage(error));
    } finally {
      setBusy(false);
    }
  };

  return (
    <Card>
      <CardHeader><h2 className="font-display text-base font-bold">Accès du professionnel</h2></CardHeader>
      <CardBody className="flex flex-col gap-4">
        {failure && <Alert tone="error">{failure}</Alert>}
        {status && <Alert tone={status.type === "success" ? "success" : "warning"}>{status.message}</Alert>}
        {status ? (
          <>
            <p className="text-sm text-text-secondary">
              Le professionnel reçoit son adresse de connexion et un lien d&apos;une heure pour choisir son mot de passe. Si le lien expire, il
              peut utiliser « Mot de passe oublié » dans l&apos;application, ou vous pouvez lui renvoyer l&apos;invitation.
            </p>
            <div><Button loading={busy} onClick={() => run({ reset: true })}>Renvoyer l&apos;invitation</Button></div>
          </>
        ) : hasOwner ? (
          <>
            <Alert tone="success">Un compte professionnel est déjà rattaché à cette fiche.</Alert>
            <p className="text-sm text-text-secondary">
              Le professionnel n&apos;a pas reçu son invitation, ou son lien a expiré avant sa première connexion ? Renvoyez-la.
            </p>
            <div><Button loading={busy} onClick={() => run({ reset: true })}>Renvoyer l&apos;invitation</Button></div>
          </>
        ) : (
          <>
            <p className="text-sm text-text-secondary">
              Cette fiche n&apos;a pas encore de compte. Saisissez l&apos;adresse personnelle du professionnel, puis créez le compte : il reçoit
              aussitôt par e-mail son identifiant et un lien pour choisir son mot de passe.
            </p>
            <Field label="E-mail du professionnel">
              <Input type="email" value={email} disabled={busy} onChange={(e) => setEmail(e.target.value)} />
            </Field>
            <div><Button loading={busy} disabled={!isPlausibleEmail(email)} onClick={() => run({ email: email.trim() })}>Créer le compte</Button></div>
          </>
        )}
      </CardBody>
    </Card>
  );
}
