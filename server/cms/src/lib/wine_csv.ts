// Portage de WineShare-pro/lib/util/wine_csv.dart : toute évolution se fait des deux côtés.

export const WINE_CSV_MAX_BYTES = 1024 * 1024; // 1 Mo
export const WINE_CSV_MAX_ROWS = 500;
export const WINE_CSV_MAX_TEXT = 200; // caractères, par intitulé / région / appellation
export const WINE_CSV_HEADERS = ["Intitulé", "Prix au verre", "Prix bouteille", "Région", "Pays", "Appellation"];

export type WineCsvFailure = "empty" | "tooLarge" | "missingColumns" | "tooManyRows" | "noRows";
export type WineCsvIssue = "columns" | "length" | "name" | "region" | "prices" | "price";

/** Champs Firestore d'une ligne de carte (même forme que `WineDraft.toFields()` sans image). */
export interface WineListFields {
    name: string;
    region: string;
    appellation: string;
    country: string;
    glassPrice: number | null;
    bottlePrice: number | null;
}

export interface WineCsvResult {
    /** Lignes valides, dans l'ordre du fichier. */
    wines: WineListFields[];
    /** [numéro de ligne dans le fichier, motif] ; l'en-tête est la ligne 1. */
    issues: [number, WineCsvIssue][];
    failure: WineCsvFailure | null;
    /** Libellés de WINE_CSV_HEADERS absents, si `failure` vaut `missingColumns`. */
    missingColumns: string[];
}

/** Tout ou rien : une seule ligne en défaut bloque l'import. */
export const wineCsvCanImport = (r: WineCsvResult): boolean => r.failure === null && r.issues.length === 0 && r.wines.length > 0;

const refusal = (failure: WineCsvFailure, missingColumns: string[] = []): WineCsvResult => ({ wines: [], issues: [], failure, missingColumns });

// Pays proposés par l'app pro (code ISO, nom affiché). « » = Autre : ni drapeau, ni suffixe de pays dans `region`.
const WINE_COUNTRIES: [string, string][] = [
    ["FR", "France"], ["IT", "Italie"], ["ES", "Espagne"], ["PT", "Portugal"], ["DE", "Allemagne"],
    ["AT", "Autriche"], ["CH", "Suisse"], ["US", "États-Unis"], ["AR", "Argentine"], ["CL", "Chili"],
    ["ZA", "Afrique du Sud"], ["AU", "Australie"], ["NZ", "Nouvelle-Zélande"], ["", "Autre"],
];

const countryName = (code: string): string => WINE_COUNTRIES.find((c) => c[0] === code.toUpperCase())?.[1] ?? "";

/** « Bordeaux » + FR → « Bordeaux, France », forme stockée. */
function composeRegion(region: string, code: string): string {
    const r = region.trim();
    const name = code === "" ? "" : countryName(code);
    return r === "" || name === "" || name === "Autre" ? r : `${r}, ${name}`;
}

/** `null` = fichier trop gros pour être lu. */
export function parseWineCsv(bytes: Uint8Array | null): WineCsvResult {
    if (bytes === null || bytes.length > WINE_CSV_MAX_BYTES) return refusal("tooLarge");
    const text = decode(bytes);
    if (text.trim() === "") return refusal("empty");

    const records = records_(text, separator(text)).filter((r) => !r.fields.every((f) => f === ""));
    const first = records[0];
    if (first === undefined) return refusal("empty");

    const cols = new Map<string, number>();
    first.fields.forEach((f, i) => { if (!cols.has(norm(f))) cols.set(norm(f), i); });
    const idx = WINE_CSV_HEADERS.map((h) => cols.get(norm(h)));
    // idx : 0 intitulé, 1 verre, 2 bouteille, 3 région, 4 pays, 5 appellation.
    const missing = [
        ...(idx[0] === undefined ? [WINE_CSV_HEADERS[0]] : []),
        ...(idx[1] === undefined && idx[2] === undefined ? [WINE_CSV_HEADERS[1], WINE_CSV_HEADERS[2]] : []),
        ...(idx[3] === undefined ? [WINE_CSV_HEADERS[3]] : []),
    ];
    if (missing.length > 0) return refusal("missingColumns", missing);

    const rows = records.slice(1);
    if (rows.length > WINE_CSV_MAX_ROWS) return refusal("tooManyRows");
    if (rows.length === 0) return refusal("noRows");

    const wines: WineListFields[] = [];
    const issues: [number, WineCsvIssue][] = [];
    const width = first.fields.length;
    for (const r of rows) {
        // Un champ non vide au-delà de l'en-tête : colonnes décalées (ex. « 6,50 » sans guillemets), le vin serait faux.
        if (r.fields.slice(width).some((f) => f !== "")) {
            issues.push([r.line, "columns"]);
            continue;
        }
        const cell = (i: number | undefined): string => (i === undefined ? "" : r.fields[i] ?? "");
        const [country, region] = countryOf(cell(idx[4]), cell(idx[3]));
        if ([cell(idx[0]), region, cell(idx[5])].some((t) => t.length > WINE_CSV_MAX_TEXT)) {
            issues.push([r.line, "length"]);
            continue;
        }
        const name = cell(idx[0]), glassText = price(cell(idx[1])), bottleText = price(cell(idx[2]));
        const glass = num(glassText), bottle = num(bottleText);
        // Même validation que le formulaire de l'app pro : un prix non vide doit être lisible et > 0.
        const badPrice = (text: string, v: number | null) => text.trim() !== "" && (v === null || v <= 0);
        if (name.trim() === "") issues.push([r.line, "name"]);
        else if (region.trim() === "") issues.push([r.line, "region"]);
        else if (glassText.trim() === "" && bottleText.trim() === "") issues.push([r.line, "prices"]);
        else if (badPrice(glassText, glass) || badPrice(bottleText, bottle)) issues.push([r.line, "price"]);
        else wines.push({ name: name.trim(), region: composeRegion(region, country), appellation: cell(idx[5]).trim(), country, glassPrice: glass, bottlePrice: bottle });
    }
    return { wines, issues, failure: null, missingColumns: [] };
}

// Windows-1252 = latin1, sauf 0x80-0x9F (€, œ, ’…) : c'est l'encodage des CSV d'Excel sous Windows.
const CP1252 = "€\u0081‚ƒ„…†‡ˆ‰Š‹Œ\u008DŽ\u008F\u0090‘’“”•–—˜™š›œ\u009DžŸ";

function decode(bytes: Uint8Array): string {
    const body = bytes.length >= 3 && bytes[0] === 0xef && bytes[1] === 0xbb && bytes[2] === 0xbf ? bytes.subarray(3) : bytes;
    try {
        return new TextDecoder("utf-8", { fatal: true, ignoreBOM: true }).decode(body);
    } catch {
        // fichiers enregistrés par Excel
        return Array.from(body, (b) => (b >= 0x80 && b <= 0x9f ? CP1252.charAt(b - 0x80) : String.fromCharCode(b))).join("");
    }
}

/** Le séparateur qui donne le plus de champs sur la première ligne non vide ; `;` à égalité. */
function separator(text: string): string {
    let best = ";", bestCount = 0;
    for (const s of [";", ",", "\t"]) {
        const n = records_(text, s, true).find((r) => r.fields.some((f) => f !== ""))?.fields.length ?? 0;
        if (n > bestCount) { best = s; bestCount = n; }
    }
    return best;
}

type WineCsvRecord = { line: number; fields: string[] };

/**
 * Analyse RFC 4180. `line` = ligne physique où commence l'enregistrement (1 = première ligne).
 * `firstOnly` : s'arrête après le premier enregistrement non vide (détection du séparateur).
 */
function records_(text: string, sep: string, firstOnly = false): WineCsvRecord[] {
    const out: WineCsvRecord[] = [];
    let fields: string[] = [], buf = "";
    let quoted = false, stop = false, line = 1, startLine = 1;

    const flush = () => {
        fields.push(buf.trim());
        buf = "";
        out.push({ line: startLine, fields });
        stop = firstOnly && fields.some((f) => f !== "");
        fields = [];
    };

    for (let i = 0; i < text.length && !stop; i++) {
        const c = text.charAt(i);
        const crlf = c === "\r" && i + 1 < text.length && text.charAt(i + 1) === "\n";
        if (quoted) {
            if (c === '"') {
                if (i + 1 < text.length && text.charAt(i + 1) === '"') {
                    buf += '"';
                    i++;
                } else quoted = false;
            } else {
                if (c === "\n" || (c === "\r" && !crlf)) line++;
                buf += c;
            }
        } else if (c === '"' && buf.trim() === "") {
            // Un guillemet n'ouvre un champ qu'en début de champ ; ailleurs (« 3" »), c'est un caractère ordinaire.
            buf = "";
            quoted = true;
        } else if (c === sep) {
            fields.push(buf.trim());
            buf = "";
        } else if (c === "\n" || c === "\r") {
            flush();
            if (crlf) i++;
            startLine = ++line;
        } else buf += c;
    }
    if (!stop && (buf !== "" || fields.length > 0)) flush();
    return out;
}

const price = (s: string): string => s.replace(/[\s   €]/g, "");

// Valeurs finies seulement : « NaN », « Infinity » et « 1e999 » ne sont pas des prix. `Number("")` vaut 0 : jamais seul.
function num(s: string): number | null {
    const t = s.trim().replaceAll(",", ".");
    if (!/^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(t)) return null;
    const v = Number(t);
    return Number.isFinite(v) ? v : null;
}

/** Code ISO (ou nom) → [code, région]. Pays vide = défaut du formulaire ; pays inconnu : code vide, et le pays saisi rejoint la région. */
function countryOf(pays: string, region: string): [string, string] {
    if (pays === "") return ["FR", region];
    const n = norm(pays);
    for (const [code, name] of WINE_COUNTRIES) {
        if ((code !== "" && norm(code) === n) || norm(name) === n) return [code, region];
    }
    return ["", region === "" ? region : `${region}, ${pays}`];
}

const ACCENTS: [string, string][] = [
    ["àâäá", "a"], ["ç", "c"], ["éèêë", "e"], ["îïí", "i"], ["ôöó", "o"], ["ùûüú", "u"], ["ÿ", "y"], ["ñ", "n"], ["œ", "oe"], ["æ", "ae"],
];

/** Minuscules, sans accents, sans caractère non alphanumérique. */
function norm(s: string): string {
    let out = s.toLowerCase();
    for (const [from, to] of ACCENTS) for (const c of from) out = out.replaceAll(c, to);
    return out.replace(/[^a-z0-9]/g, "");
}
