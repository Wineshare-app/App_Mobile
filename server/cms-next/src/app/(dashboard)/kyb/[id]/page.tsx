"use client";

import { useMemo, useState } from "react";
import { useParams } from "next/navigation";
import { toast } from "sonner";
import { doc } from "firebase/firestore";
import { getBlob, ref as storageRef } from "firebase/storage";
import { db, storage } from "@/lib/firebase/client";
import { useDocumentData } from "@/lib/firebase/hooks";
import {
  KYB_STATUSES, type KybDocument, type KybDossier, kybDocuments, kybExtension, kybFileName, kybStatusLabel, kybStatusTone,
} from "@/lib/kyb";
import { ClaimedEstablishment } from "@/components/kyb/ClaimedEstablishment";
import { DecisionDialog } from "@/components/kyb/DecisionDialog";
import { PageHeader } from "@/components/ui/PageHeader";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Badge, type BadgeTone } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";

const TONE_MAP: Record<(typeof KYB_STATUSES)[number]["tone"] | "neutral", BadgeTone> = {
  warning: "warning", success: "success", danger: "danger", neutral: "neutral",
};

const formatDate = (value: unknown): string =>
  value instanceof Date && !Number.isNaN(value.getTime()) ? value.toLocaleString("fr-FR", { dateStyle: "long", timeStyle: "short" }) : "—";

/** Message d'échec d'une lecture Storage. Sans CORS sur le bucket, le navigateur bloque la réponse et le SDK ne rend qu'une erreur générique. */
function storageErrorMessage(error: unknown): string {
  const code = (error as { code?: string } | null)?.code;
  if (code === "storage/object-not-found") return "Fichier introuvable dans le Storage : le professionnel ne l'a peut-être pas envoyé.";
  if (code === "storage/unauthorized") return "Accès refusé par les règles Storage : seul un administrateur peut lire les pièces.";
  if (error instanceof Error && error.message === "popup") return "Le navigateur a bloqué l'ouverture d'un nouvel onglet : autorisez-le pour ce site.";
  if (error instanceof Error && error.message === "type") return "Type de fichier inattendu : la pièce n'est pas ouverte (utilisez « Télécharger »).";
  return "Impossible de lire la pièce. En production, vérifiez la configuration CORS du bucket Storage.";
}

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="flex flex-col gap-1">
      <span className="text-xs text-text-secondary">{label}</span>
      <span className="text-sm text-text">{children}</span>
    </div>
  );
}

export default function KybDetailPage() {
  const { id } = useParams<{ id: string }>();
  const ref = useMemo(() => doc(db(), "kyb", id), [id]);
  const { data: dossier, error: loadError } = useDocumentData<KybDossier>(ref);
  const [busy, setBusy] = useState<string | null>(null);
  const [deciding, setDeciding] = useState<"approve" | "reject" | null>(null);

  if (loadError) return <Alert tone="error">Le dossier n&apos;a pas pu être lu.</Alert>;
  if (dossier === undefined) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (dossier === null) return <Alert tone="error">Ce dossier n&apos;existe plus.</Alert>;

  /**
   * `getBlob` lit la pièce avec le jeton de l'administrateur (jamais `getDownloadURL` : aucune URL publique n'existe). L'onglet est
   * ouvert avant l'attente, dans le geste de l'utilisateur, sinon certains navigateurs le bloquent.
   */
  const fetchDocument = async (piece: KybDocument, mode: "open" | "download") => {
    if (piece.path === null) return;
    setBusy(`${piece.key}:${mode}`);
    const tab = mode === "open" ? window.open("", "_blank") : null;
    try {
      if (mode === "open" && !tab) throw new Error("popup");
      const blob = await getBlob(storageRef(storage(), piece.path));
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
      toast.error(storageErrorMessage(error), { duration: 10_000 });
    } finally {
      setBusy(null);
    }
  };

  const status = KYB_STATUSES.find((s) => s.id === dossier.kybStatus);

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title={dossier.companyName || "Dossier KYB"} actions={status && <Badge tone={TONE_MAP[kybStatusTone(dossier.kybStatus)]}>{kybStatusLabel(dossier.kybStatus)}</Badge>} />

      <Card>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Raison sociale">{dossier.companyName || "—"}</Field>
          <Field label="Identifiant du professionnel">{id}</Field>
          <Field label="Nom">{dossier.lastName || "—"}</Field>
          <Field label="Prénom">{dossier.firstName || "—"}</Field>
          <Field label="Soumis le">{dossier.migrated ? "Dossier repris (aucune soumission)" : formatDate(dossier.submittedAt)}</Field>
          <Field label="Dernier examen">
            {dossier.reviewedAt ? formatDate(dossier.reviewedAt) : "—"}
            {dossier.reviewedBy ? ` (${dossier.reviewedBy === "reprise" ? "reprise automatique" : dossier.reviewedBy})` : ""}
          </Field>
        </CardBody>
      </Card>

      {dossier.claimEstablishmentId && <ClaimedEstablishment id={dossier.claimEstablishmentId} result={dossier.claimResult} />}

      {dossier.rejectionReason && (
        <Alert tone={dossier.kybStatus === "REJECTED" ? "error" : "warning"}>
          <strong>{dossier.kybStatus === "REJECTED" ? "Motif du refus" : "Motif du refus précédent"}</strong>
          <div className="whitespace-pre-wrap">{dossier.rejectionReason}</div>
        </Alert>
      )}

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Pièces</h2></CardHeader>
        <CardBody className="flex flex-col gap-3">
          {dossier.migrated ? (
            <Alert tone="info">Dossier repris sans pièces.</Alert>
          ) : kybDocuments(dossier).map((piece) => (
            <div key={piece.key} className="flex flex-wrap items-center justify-between gap-3 rounded-field border border-border p-3">
              <span className="text-sm font-medium text-text">{piece.label}</span>
              {piece.path === null ? <span className="text-sm text-text-secondary">Non fournie</span> : (
                <div className="flex gap-2">
                  <Button size="sm" variant="secondary" loading={busy === `${piece.key}:open`} disabled={busy !== null} onClick={() => fetchDocument(piece, "open")}>Ouvrir</Button>
                  <Button size="sm" variant="secondary" loading={busy === `${piece.key}:download`} disabled={busy !== null} onClick={() => fetchDocument(piece, "download")}>Télécharger</Button>
                </div>
              )}
            </div>
          ))}
        </CardBody>
      </Card>

      {dossier.kybStatus === "PENDING" && (
        <div className="flex gap-3">
          <Button onClick={() => setDeciding("approve")}>Accepter</Button>
          <Button variant="destructive" onClick={() => setDeciding("reject")}>Refuser</Button>
        </div>
      )}

      {deciding && <DecisionDialog approve={deciding === "approve"} entityId={id} claims={Boolean(dossier.claimEstablishmentId)} onClose={() => setDeciding(null)} />}
    </div>
  );
}
