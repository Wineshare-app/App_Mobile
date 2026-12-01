import { useRef, useState } from "react";
import { collection, doc, getDocs, getFirestore, limit, orderBy, query, serverTimestamp, writeBatch } from "firebase/firestore";
import { type EntityCustomViewParams, useSnackbarController } from "@firecms/core";
import { Alert, LoadingButton, Typography } from "@firecms/ui";

import type { Establishment } from "./establishments.ts";
import {
    parseWineCsv, WINE_CSV_MAX_BYTES, type WineCsvFailure, type WineCsvIssue, type WineCsvResult, type WineListFields, wineCsvCanImport,
} from "../lib/wine_csv.ts";

/** Vins par `writeBatch` : 20 écritures, et au plus 10 `exists` dans les règles. */
const WINE_IMPORT_BATCH = 10;
const MAX_ISSUES_SHOWN = 5;

const plural = (n: number) => n > 1;

const FAILURES: Record<Exclude<WineCsvFailure, "missingColumns">, string> = {
    empty: "Ce fichier est vide.",
    tooLarge: "Ce fichier dépasse 1 Mo.",
    tooManyRows: "Ce fichier contient plus de 500 vins.",
    noRows: "Ce fichier ne contient aucun vin.",
};

const ISSUES: Record<WineCsvIssue, (line: number) => string> = {
    name: (n) => `Ligne ${n} : intitulé manquant.`,
    region: (n) => `Ligne ${n} : région manquante.`,
    prices: (n) => `Ligne ${n} : indiquez au moins un prix.`,
    price: (n) => `Ligne ${n} : indiquez un prix positif.`,
    columns: (n) => `Ligne ${n} : trop de colonnes.`,
    length: (n) => `Ligne ${n} : texte trop long (200 caractères au plus).`,
};

const refusalMessage = (r: WineCsvResult): string | null =>
    r.failure === null ? null : r.failure === "missingColumns" ? `Colonnes manquantes : ${r.missingColumns.join(", ")}.` : FAILURES[r.failure];

/** Écrit les vins à la fin de la carte : le rang de départ est relu, puis un lot par tranche de 10 vins ; `onDone` reçoit le nombre de vins écrits après chaque lot. */
async function writeWines(estId: string, wines: WineListFields[], onDone: (written: number) => void) {
    const db = getFirestore();
    const top = await getDocs(query(collection(db, "establishments", estId, "wineList"), orderBy("rank", "desc"), limit(1)));
    const topRank: unknown = top.docs[0]?.get("rank");
    let rank = typeof topRank === "number" ? topRank + 1 : 0;
    for (let i = 0; i < wines.length; i += WINE_IMPORT_BATCH) {
        const batch = writeBatch(db);
        for (const fields of wines.slice(i, i + WINE_IMPORT_BATCH)) {
            const wineRef = doc(collection(db, "wines"));
            batch.set(wineRef, {
                name: fields.name, region: fields.region, appellation: fields.appellation, country: fields.country,
                establishmentIds: [estId], createdAt: serverTimestamp(),
            });
            batch.set(doc(collection(db, "establishments", estId, "wineList")), {
                ...fields, wineId: wineRef.id, rank: rank++, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
            });
        }
        await batch.commit();
        onDone(Math.min(i + WINE_IMPORT_BATCH, wines.length));
    }
}

/** Onglet « Carte des vins » d'un établissement : import d'un CSV, ajouté à la fin de la carte actuelle. */
export function WineListImportView({ entity }: EntityCustomViewParams<Establishment>) {
    const snackbar = useSnackbarController();
    const input = useRef<HTMLInputElement>(null);
    const [result, setResult] = useState<WineCsvResult | null>(null);
    const [done, setDone] = useState(0);
    const [importing, setImporting] = useState(false);
    const [error, setError] = useState<string | null>(null);
    const [success, setSuccess] = useState<string | null>(null);
    if (!entity) return null;

    const choose = async (file: File | undefined) => {
        setDone(0);
        setError(null);
        setSuccess(null);
        setResult(file ? parseWineCsv(file.size > WINE_CSV_MAX_BYTES ? null : new Uint8Array(await file.arrayBuffer())) : null);
    };

    const run = async () => {
        if (!result) return;
        const total = result.wines.length;
        let written = done;
        setImporting(true);
        setError(null);
        try {
            await writeWines(entity.id, result.wines.slice(done), (n) => { written = done + n; setDone(written); });
            const message = `${total} ${plural(total) ? "vins ajoutés" : "vin ajouté"} à la carte.`;
            setSuccess(message);
            snackbar.open({ type: "success", message });
            setResult(null);
            setDone(0);
            if (input.current) input.current.value = "";
        } catch (e) {
            console.error("Carte des vins : import", e);
            const refused = (e as { code?: string } | null)?.code === "permission-denied";
            setError(`Import interrompu : ${written} vin(s) importé(s) sur ${total}.`
                + (refused ? " Écriture refusée par les règles Firestore : règles à jour déployées, compte administrateur ?" : "")
                + " Cliquez de nouveau sur « Importer sur la carte » pour importer les vins restants.");
        } finally {
            setImporting(false);
        }
    };

    const refusal = result ? refusalMessage(result) : null;
    const shown = result?.issues.slice(0, MAX_ISSUES_SHOWN) ?? [];
    const hidden = (result?.issues.length ?? 0) - shown.length;
    const total = result?.wines.length ?? 0;

    return (
        <div className="w-full max-w-3xl mx-auto p-6 flex flex-col gap-8">
            <section className="flex flex-col gap-3">
                <Typography variant="h6">Modèle à remplir</Typography>
                <a href="/modele-carte-des-vins.csv" download className="underline text-primary">Télécharger le fichier modèle</a>
                <Typography variant="body2">Une ligne par vin. Obligatoires : intitulé, région, un prix (verre ou bouteille). Facultatifs : pays, appellation.</Typography>
            </section>

            <section className="flex flex-col gap-3">
                <Typography variant="h6">Fichier CSV</Typography>
                <input ref={input} type="file" accept=".csv,text/csv" disabled={importing} onChange={(event) => choose(event.target.files?.[0])}/>
                {refusal && <Alert color="error">{refusal}</Alert>}
                {result && !refusal && result.issues.length > 0 && (
                    <Alert color="error">
                        {shown.map(([line, issue]) => <div key={line}>{ISSUES[issue](line)}</div>)}
                        {hidden > 0 && <div>{hidden > 1 ? `et ${hidden} autres lignes à corriger.` : "et 1 autre ligne à corriger."}</div>}
                    </Alert>
                )}
                {result && wineCsvCanImport(result) && (
                    <Alert color="info">
                        <div>{total > 1 ? `${total} vins prêts à importer` : "1 vin prêt à importer"}</div>
                        <div>Les vins s'ajoutent à la fin de la carte actuelle ; rien n'est remplacé.</div>
                    </Alert>
                )}
            </section>

            <section className="flex flex-col gap-3">
                <div>
                    <LoadingButton loading={importing} disabled={!result || !wineCsvCanImport(result) || importing} onClick={run}>
                        {importing ? `Import en cours : ${done} sur ${total}` : "Importer sur la carte"}
                    </LoadingButton>
                </div>
                {error && <Alert color="error">{error}</Alert>}
                {success && <Alert color="success">{success}</Alert>}
            </section>
        </div>
    );
}
