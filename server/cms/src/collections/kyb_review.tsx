import { type ReactNode, useEffect, useState } from "react";
import { doc, getDoc, getFirestore, serverTimestamp, updateDoc } from "firebase/firestore";
import { getBlob, getStorage, ref } from "firebase/storage";
import { type EntityCustomViewParams, useAuthController, useSnackbarController } from "@firecms/core";
import { Alert, Button, Chip, Dialog, DialogActions, DialogContent, DialogTitle, LoadingButton, TextField, Typography } from "@firecms/ui";

import {
    KYB_STATUSES, type KybDocument, type KybDossier, kybClaimResultLabel, kybDecision, kybDocuments, kybExtension, kybFileName, kybStatusLabel, REJECTION_REASON_MAX,
} from "../lib/kyb.ts";

const formatDate = (value: unknown): string =>
    value instanceof Date && !Number.isNaN(value.getTime()) ? value.toLocaleString("fr-FR", { dateStyle: "long", timeStyle: "short" }) : "—";

/** Message d'échec d'une lecture Storage. Sans CORS sur le bucket, le navigateur bloque la réponse et le SDK ne rend qu'une erreur générique. */
function storageErrorMessage(error: unknown): string {
    const code = (error as { code?: string } | null)?.code;
    if (code === "storage/object-not-found") return "Fichier introuvable dans le Storage : le professionnel ne l'a peut-être pas envoyé.";
    if (code === "storage/unauthorized") return "Accès refusé par les règles Storage : seul un administrateur peut lire les pièces.";
    if (error instanceof Error && error.message === "popup") return "Le navigateur a bloqué l'ouverture d'un nouvel onglet : autorisez-le pour ce site.";
    if (error instanceof Error && error.message === "type") return "Type de fichier inattendu : la pièce n'est pas ouverte (utilisez « Télécharger »).";
    return "Impossible de lire la pièce. En production, vérifiez la configuration CORS du bucket Storage (cms/storage-cors.json, voir le README).";
}

function Field({ label, children }: { label: string; children: ReactNode }) {
    return (
        <div className="flex flex-col gap-1">
            <Typography variant="caption" color="secondary">{label}</Typography>
            <Typography variant="body1">{children}</Typography>
        </div>
    );
}

/**
 * Fiche que le professionnel demande à récupérer : son nom, son adresse et son propriétaire actuel, lus avec l'identité de l'administrateur.
 * À la validation, le serveur rattache cette fiche au professionnel si elle n'a toujours pas de propriétaire : l'administrateur compare
 * donc ici la fiche avec la raison sociale du KBIS avant d'accepter.
 */
function ClaimedEstablishment({ id, result }: { id: string; result: string | null | undefined }) {
    const [fiche, setFiche] = useState<{ name: string; where: string; owned: boolean } | "missing" | "error" | null>(null);
    useEffect(() => {
        let alive = true;
        setFiche(null);
        getDoc(doc(getFirestore(), "establishments", id)).then((snap) => {
            if (!alive) return;
            if (!snap.exists()) return setFiche("missing");
            const d = snap.data();
            const where = [d.address, [d.postalCode, d.city].filter(Boolean).join(" ")].filter((p) => typeof p === "string" && p.trim() !== "").join(", ");
            setFiche({ name: String(d.name ?? id), where, owned: typeof d.ownerUid === "string" && d.ownerUid !== "" });
        }, () => alive && setFiche("error"));
        return () => { alive = false; };
    }, [id]);
    const outcome = kybClaimResultLabel(result);
    return (
        <section className="flex flex-col gap-3">
            <Typography variant="h6">Établissement demandé</Typography>
            {fiche === null ? <Typography variant="body2" color="secondary">Chargement de la fiche…</Typography>
                : fiche === "error" ? <Alert color="warning">La fiche demandée n'a pas pu être lue (identifiant {id}).</Alert>
                : fiche === "missing" ? <Alert color="error">La fiche demandée (identifiant {id}) n'existe plus.</Alert>
                : (
                    <div className="rounded-lg border border-surface-200 dark:border-surface-700 p-3 flex flex-col gap-1">
                        <Typography variant="subtitle2">{fiche.name}</Typography>
                        {fiche.where && <Typography variant="body2" color="secondary">{fiche.where}</Typography>}
                        <Typography variant="caption" color="secondary">Identifiant : {id}</Typography>
                        {fiche.owned && !outcome && <Alert color="warning">Cette fiche a déjà un propriétaire : elle ne pourra pas être rattachée à ce professionnel.</Alert>}
                    </div>
                )}
            {outcome && <Alert color={result === "ATTACHED" ? "success" : "error"}>{outcome}</Alert>}
        </section>
    );
}

/** Onglet « Examen » d'un dossier KYB : informations, pièces lues avec l'identité de l'administrateur, décision. */
export function KybReviewView({ entity }: EntityCustomViewParams<KybDossier>) {
    const snackbar = useSnackbarController();
    const [busy, setBusy] = useState<string | null>(null);
    const [deciding, setDeciding] = useState<"approve" | "reject" | null>(null);
    if (!entity) return null;
    const dossier = entity.values;
    const status = KYB_STATUSES.find((s) => s.id === dossier.kybStatus);

    /**
     * `getBlob` lit la pièce avec le jeton de l'administrateur (jamais `getDownloadURL` : aucune URL publique n'existe). L'onglet est ouvert avant l'attente,
     * dans le geste de l'utilisateur, sinon certains navigateurs le bloquent ; l'URL du blob est révoquée plus tard (après 60 s, ou à la fermeture de la page).
     */
    const fetchDocument = async (piece: KybDocument, mode: "open" | "download") => {
        if (piece.path === null) return;
        setBusy(`${piece.key}:${mode}`);
        const tab = mode === "open" ? window.open("", "_blank") : null;
        try {
            if (mode === "open" && !tab) throw new Error("popup");
            const blob = await getBlob(ref(getStorage(), piece.path));
            // Le type vient du fichier envoyé par le professionnel : seul un PDF ou une image s'ouvre dans l'origine du back-office.
            if (mode === "open" && kybExtension(blob.type) === "") throw new Error("type");
            const url = URL.createObjectURL(blob);
            if (tab) tab.location.href = url;
            else {
                const link = document.createElement("a");
                link.href = url;
                link.download = kybFileName(dossier.companyName, piece.key, blob.type);
                link.click();
            }
            setTimeout(() => URL.revokeObjectURL(url), 60_000);
        } catch (error) {
            tab?.close();
            console.error(`KYB : lecture de la pièce ${piece.key}`, error);
            snackbar.open({ type: "error", message: storageErrorMessage(error), autoHideDuration: 10_000 });
        } finally {
            setBusy(null);
        }
    };

    return (
        <div className="w-full max-w-3xl mx-auto p-6 flex flex-col gap-8">
            <div className="flex flex-wrap items-center gap-3">
                <Typography variant="h5">{dossier.companyName || "Dossier KYB"}</Typography>
                <Chip colorScheme={status?.color}>{kybStatusLabel(dossier.kybStatus)}</Chip>
            </div>

            <section className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <Field label="Raison sociale">{dossier.companyName || "—"}</Field>
                <Field label="Identifiant du professionnel">{entity.id}</Field>
                <Field label="Nom">{dossier.lastName || "—"}</Field>
                <Field label="Prénom">{dossier.firstName || "—"}</Field>
                <Field label="Soumis le">{dossier.migrated ? "Dossier repris (aucune soumission)" : formatDate(dossier.submittedAt)}</Field>
                <Field label="Dernier examen">
                    {dossier.reviewedAt ? formatDate(dossier.reviewedAt) : "—"}
                    {dossier.reviewedBy ? ` (${dossier.reviewedBy === "reprise" ? "reprise automatique" : dossier.reviewedBy})` : ""}
                </Field>
            </section>

            {dossier.claimEstablishmentId && <ClaimedEstablishment id={dossier.claimEstablishmentId} result={dossier.claimResult}/>}

            {dossier.rejectionReason && (
                <Alert color={dossier.kybStatus === "REJECTED" ? "error" : "warning"}>
                    <strong>{dossier.kybStatus === "REJECTED" ? "Motif du refus" : "Motif du refus précédent"}</strong>
                    <div className="whitespace-pre-wrap">{dossier.rejectionReason}</div>
                </Alert>
            )}

            <section className="flex flex-col gap-3">
                <Typography variant="h6">Pièces</Typography>
                {dossier.migrated ? (
                    <Alert color="info">Dossier repris sans pièces.</Alert>
                ) : kybDocuments(dossier).map((piece) => (
                    <div key={piece.key} className="rounded-lg border border-surface-200 dark:border-surface-700 p-3 flex flex-wrap items-center justify-between gap-3">
                        <Typography variant="subtitle2">{piece.label}</Typography>
                        {piece.path === null ? <Typography variant="body2" color="secondary">Non fournie</Typography> : (
                            <div className="flex gap-2">
                                <LoadingButton size="small" variant="outlined" loading={busy === `${piece.key}:open`} disabled={busy !== null}
                                               onClick={() => fetchDocument(piece, "open")}>Ouvrir</LoadingButton>
                                <LoadingButton size="small" variant="outlined" loading={busy === `${piece.key}:download`} disabled={busy !== null}
                                               onClick={() => fetchDocument(piece, "download")}>Télécharger</LoadingButton>
                            </div>
                        )}
                    </div>
                ))}
            </section>

            {dossier.kybStatus === "PENDING" && (
                <section className="flex gap-3">
                    <Button onClick={() => setDeciding("approve")}>Accepter</Button>
                    <Button variant="outlined" color="error" onClick={() => setDeciding("reject")}>Refuser</Button>
                </section>
            )}

            {deciding && <DecisionDialog approve={deciding === "approve"} entityId={entity.id} claims={Boolean(dossier.claimEstablishmentId)} onClose={() => setDeciding(null)}/>}
        </div>
    );
}

/** Confirmation de la décision. L'état du dossier affiché vient de FireCMS, qui écoute le document : il change dès que l'écriture est enregistrée. */
function DecisionDialog({ approve, entityId, claims, onClose }: { approve: boolean; entityId: string; claims: boolean; onClose: () => void }) {
    const authController = useAuthController();
    const snackbar = useSnackbarController();
    const [reason, setReason] = useState("");
    const [saving, setSaving] = useState(false);
    const decision = kybDecision(approve, reason);

    const confirm = async () => {
        const uid = authController.user?.uid;
        if (decision.error !== null || !decision.update) return;
        if (!uid) {
            snackbar.open({ type: "error", message: "Session expirée : reconnectez-vous au back-office." });
            return;
        }
        setSaving(true);
        try {
            // Les règles Firestore n'autorisent à un administrateur que ces quatre champs, `reviewedAt` à l'horodatage serveur et `reviewedBy` à son uid.
            await updateDoc(doc(getFirestore(), "kyb", entityId), { ...decision.update, reviewedAt: serverTimestamp(), reviewedBy: uid });
            snackbar.open({ type: "success", message: approve ? "Dossier accepté." : "Dossier refusé." });
            onClose();
        } catch (error) {
            console.error("KYB : enregistrement de la décision", error);
            const code = (error as { code?: string } | null)?.code;
            snackbar.open({
                type: "error",
                message: code === "permission-denied"
                    ? "Décision refusée par les règles Firestore : le dossier a peut-être déjà été traité, ou votre compte n'est plus administrateur."
                    : "La décision n'a pas pu être enregistrée. Réessayez.",
            });
        } finally {
            setSaving(false);
        }
    };

    return (
        <Dialog open onOpenChange={(open) => { if (!open && !saving) onClose(); }} maxWidth="lg" fullWidth>
            <DialogTitle variant="h6">{approve ? "Accepter ce dossier ?" : "Refuser ce dossier"}</DialogTitle>
            <DialogContent className="flex flex-col gap-3">
                {approve ? (
                    <>
                        <Typography>Le professionnel retrouvera l'accès complet à l'application WineShare Pro.</Typography>
                        {claims && <Typography>Il a demandé à récupérer une fiche existante : elle lui sera rattachée automatiquement si elle n'a toujours pas de propriétaire.</Typography>}
                    </>
                ) : (
                    <>
                        <Typography>Le motif est obligatoire : il sera communiqué au professionnel, qui pourra soumettre à nouveau son dossier.</Typography>
                        <TextField multiline minRows={4} autoFocus label="Motif du refus" value={reason} disabled={saving}
                                   error={reason !== "" && decision.error !== null}
                                   onChange={(event) => setReason(event.target.value)}/>
                        <div className="flex justify-between gap-3">
                            <Typography variant="caption" color="error">{reason !== "" && decision.error !== null ? decision.error : ""}</Typography>
                            <Typography variant="caption" color="secondary">{reason.trim().length} / {REJECTION_REASON_MAX}</Typography>
                        </div>
                    </>
                )}
            </DialogContent>
            <DialogActions>
                <Button variant="text" disabled={saving} onClick={onClose}>Annuler</Button>
                <LoadingButton color={approve ? "primary" : "error"} loading={saving} disabled={decision.error !== null} onClick={confirm}>
                    {approve ? "Confirmer l'acceptation" : "Confirmer le refus"}
                </LoadingButton>
            </DialogActions>
        </Dialog>
    );
}
