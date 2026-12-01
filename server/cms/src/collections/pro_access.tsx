import { useEffect, useState } from "react";
import { getApp } from "firebase/app";
import { getFunctions, httpsCallable } from "firebase/functions";
import { type EntityCustomViewParams, useSnackbarController } from "@firecms/core";
import { Alert, Button, LoadingButton, TextField, Typography } from "@firecms/ui";

import type { Establishment } from "./establishments.ts";
import { isPlausibleEmail, proAccessErrorMessage, proAccessMessage } from "../lib/pro_access.ts";

/** Les fonctions du projet sont déployées en europe-west9 : sans la région, l'appel part vers us-central1 et échoue. */
export const createProAccount = () => httpsCallable<{ email?: string; establishmentId: string; reset?: boolean }, { uid: string; email: string; password: string }>(getFunctions(getApp(), "europe-west9"), "createProAccount");

/** Onglet « Accès du professionnel » : crée le compte du professionnel pour cette fiche (ou renouvelle son mot de passe avant sa première connexion) et affiche les identifiants à lui transmettre. */
export function ProAccessView({ entity }: EntityCustomViewParams<Establishment>) {
    const snackbar = useSnackbarController();
    const [email, setEmail] = useState("");
    const [busy, setBusy] = useState(false);
    // En mémoire seulement : jamais stocké (ni localStorage, ni URL, ni Firestore).
    const [credentials, setCredentials] = useState<{ email: string; password: string } | null>(null);
    const [reset, setReset] = useState(false);
    const [failure, setFailure] = useState<string | null>(null);
    const entityId = entity?.id;
    // Autre fiche dans le même onglet : ne jamais montrer (ni copier) les identifiants de la précédente.
    useEffect(() => {
        setEmail("");
        setCredentials(null);
        setReset(false);
        setFailure(null);
    }, [entityId]);
    if (!entity) return null;
    const hasOwner = Boolean(entity.values.ownerUid) || credentials !== null;

    const run = async (data: { email?: string; reset?: boolean }) => {
        setBusy(true);
        setFailure(null);
        try {
            const { data: result } = await createProAccount()({ ...data, establishmentId: entity.id });
            // Ancienne version de la fonction (déploiement non synchronisé) : pas de mot de passe rendu, donc rien à transmettre.
            if (typeof result.password !== "string" || typeof result.email !== "string") {
                const message = "Réponse inattendue du serveur : rechargez la page, puis vérifiez l'état de la fiche avant de recommencer.";
                setFailure(message);
                snackbar.open({ type: "error", message, autoHideDuration: 10_000 });
                return;
            }
            setReset(data.reset === true);
            setCredentials({ email: result.email, password: result.password });
        } catch (error) {
            const message = proAccessErrorMessage(error);
            setFailure(message);
            snackbar.open({ type: "error", message, autoHideDuration: 10_000 });
        } finally {
            setBusy(false);
        }
    };

    const copy = async () => {
        try {
            await navigator.clipboard.writeText(proAccessMessage(credentials!.email, credentials!.password));
            snackbar.open({ type: "success", message: "Message copié." }); // sans le mot de passe
        } catch {
            snackbar.open({ type: "error", message: "La copie a échoué : sélectionnez le message et copiez-le à la main." });
        }
    };

    return (
        <div className="w-full max-w-3xl mx-auto p-6 flex flex-col gap-6">
            <Typography variant="h5">Accès du professionnel</Typography>
            {failure && <Alert color="error">{failure}</Alert>}
            {credentials ? (
                <>
                    <Alert color="success">{reset ? "Nouveau mot de passe généré." : "Compte créé."}</Alert>
                    <Alert color="warning">Ces identifiants ne sont affichés qu'une seule fois : copiez le message et transmettez-le au professionnel.</Alert>
                    <TextField label="Message à transmettre" value={proAccessMessage(credentials.email, credentials.password)}
                               onChange={() => undefined} multiline minRows={9}/>
                    <div>
                        <Button onClick={copy}>Copier le message</Button>
                    </div>
                </>
            ) : hasOwner ? (
                <>
                    <Alert color="success">Un compte professionnel est déjà rattaché à cette fiche.</Alert>
                    <Typography>Mot de passe perdu avant la première connexion du professionnel ? Générez-en un nouveau : il remplace le précédent. Une fois connecté, il utilise « Mot de passe oublié » dans l'application.</Typography>
                    <div>
                        <LoadingButton loading={busy} onClick={() => run({ reset: true })}>Nouveau mot de passe</LoadingButton>
                    </div>
                </>
            ) : (
                <>
                    <Typography>Cette fiche n'a pas encore de compte. Rien n'est envoyé : saisissez l'adresse personnelle du professionnel, puis créez le compte. Les identifiants s'affichent ici, pour que vous les lui transmettiez vous-même.</Typography>
                    <TextField label="E-mail du professionnel" type="email" value={email} disabled={busy}
                               onChange={(event) => setEmail(event.target.value)}/>
                    <div>
                        <LoadingButton loading={busy} disabled={!isPlausibleEmail(email)} onClick={() => run({ email: email.trim() })}>Créer le compte</LoadingButton>
                    </div>
                </>
            )}
        </div>
    );
}
