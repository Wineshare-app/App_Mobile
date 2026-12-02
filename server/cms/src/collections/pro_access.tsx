import { useEffect, useState } from "react";
import { getApp } from "firebase/app";
import { getFunctions, httpsCallable } from "firebase/functions";
import { type EntityCustomViewParams, useSnackbarController } from "@firecms/core";
import { Alert, LoadingButton, TextField, Typography } from "@firecms/ui";

import type { Establishment } from "./establishments.ts";
import { isPlausibleEmail, proAccessErrorMessage, proAccessStatus } from "../lib/pro_access.ts";

/** Les fonctions du projet sont déployées en europe-west9 : sans la région, l'appel part vers us-central1 et échoue. */
export const createProAccount = () => httpsCallable<{ email?: string; establishmentId: string; reset?: boolean }, { uid: string; email: string; emailSent: boolean }>(getFunctions(getApp(), "europe-west9"), "createProAccount");

/** Onglet « Accès du professionnel » : crée le compte du professionnel pour cette fiche (ou lui renvoie son invitation avant sa première connexion). Il reçoit par e-mail son adresse et un lien pour choisir son mot de passe : rien à lui transmettre. */
export function ProAccessView({ entity }: EntityCustomViewParams<Establishment>) {
    const snackbar = useSnackbarController();
    const [email, setEmail] = useState("");
    const [busy, setBusy] = useState(false);
    const [status, setStatus] = useState<ReturnType<typeof proAccessStatus> | null>(null);
    const [failure, setFailure] = useState<string | null>(null);
    const entityId = entity?.id;
    // Autre fiche dans le même onglet : ne jamais montrer l'état d'envoi de la précédente.
    useEffect(() => {
        setEmail("");
        setStatus(null);
        setFailure(null);
    }, [entityId]);
    if (!entity) return null;
    const hasOwner = Boolean(entity.values.ownerUid) || status !== null;

    const run = async (data: { email?: string; reset?: boolean }) => {
        setBusy(true);
        setFailure(null);
        try {
            const { data: result } = await createProAccount()({ ...data, establishmentId: entity.id });
            // Ancienne version de la fonction (déploiement non synchronisé) : pas d'état d'envoi, on ne peut pas dire si le professionnel a reçu quelque chose.
            if (typeof result.emailSent !== "boolean" || typeof result.email !== "string") {
                const message = "Réponse inattendue du serveur : rechargez la page, puis vérifiez l'état de la fiche avant de recommencer.";
                setFailure(message);
                snackbar.open({ type: "error", message, autoHideDuration: 10_000 });
                return;
            }
            setStatus(proAccessStatus(result.email, result.emailSent, data.reset === true));
        } catch (error) {
            const message = proAccessErrorMessage(error);
            setFailure(message);
            snackbar.open({ type: "error", message, autoHideDuration: 10_000 });
        } finally {
            setBusy(false);
        }
    };

    return (
        <div className="w-full max-w-3xl mx-auto p-6 flex flex-col gap-6">
            <Typography variant="h5">Accès du professionnel</Typography>
            {failure && <Alert color="error">{failure}</Alert>}
            {status && <Alert color={status.type}>{status.message}</Alert>}
            {status ? (
                <>
                    <Typography>Le professionnel reçoit son adresse de connexion et un lien d'une heure pour choisir son mot de passe. Si le lien expire, il peut utiliser « Mot de passe oublié » dans l'application, ou vous pouvez lui renvoyer l'invitation.</Typography>
                    <div>
                        <LoadingButton loading={busy} onClick={() => run({ reset: true })}>Renvoyer l'invitation</LoadingButton>
                    </div>
                </>
            ) : hasOwner ? (
                <>
                    <Alert color="success">Un compte professionnel est déjà rattaché à cette fiche.</Alert>
                    <Typography>Le professionnel n'a pas reçu son invitation, ou son lien a expiré avant sa première connexion ? Renvoyez-la : il reçoit un nouveau lien pour choisir son mot de passe. Une fois connecté, il utilise « Mot de passe oublié » dans l'application.</Typography>
                    <div>
                        <LoadingButton loading={busy} onClick={() => run({ reset: true })}>Renvoyer l'invitation</LoadingButton>
                    </div>
                </>
            ) : (
                <>
                    <Typography>Cette fiche n'a pas encore de compte. Saisissez l'adresse personnelle du professionnel, puis créez le compte : il reçoit aussitôt par e-mail son identifiant et un lien pour choisir son mot de passe.</Typography>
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
