/**
 * Masquage de ce qui part au journal. Les handlers du skeleton (non modifiables) y écrivent des liens d'action Firebase,
 * des jetons, la requête Express entière et l'erreur HTTP brute de MailerSend, en-tête `Authorization` compris :
 * le filtrage se fait donc à l'entrée de `logger` (runtime/firebase.ts), pas appel par appel.
 * Pur, sans dépendance, ne lève jamais.
 * Les valeurs sont reconnues par leur forme ou par le nom de leur clé (secrets, jetons, adresses e-mail).
 */
const MASK = "[masqué]";
const FAILED = "[masquage impossible]";
const MAX_DEPTH = 4;
const MAX_KEYS = 30;

/** Noms de clé d'objet ou de paramètre d'URL dont la valeur est un secret (`fcmToken`, `id_token`, `x-api-key`… par inclusion). */
const SENSITIVE = "authorization|cookie|passw(?:or)?d|secret|token|api[-_]?key|oobcode";
const SENSITIVE_KEY = new RegExp(SENSITIVE, "i");

/**
 * Longueur balayée d'une chaîne : au-delà, seul le début est gardé. Les expressions régulières coûtent un temps linéaire mais pas
 * nul (7 à 15 s mesurées sur un poste de développement pour un jeton de 30 Mo envoyé à `deleteAccountByEmail`, boucle
 * d'évènements bloquée), et rien d'utile au diagnostic ne tient en plus de 10 000 caractères.
 */
const MAX_TEXT = 10_000;
/** Caractères sur lesquels s'arrête la valeur d'un paramètre, donc tout secret reconnu par les règles. */
const BREAK = /[\s"'<>&]/;

/**
 * Appliquées dans l'ordre. Les préfixes de longueur libre sont bornés ({0,20}, {1,40}, {0,63}) pour qu'aucune règle ne relise la
 * suite de la chaîne depuis chaque position : le formulaire de contact est journalisé tel quel, une chaîne hostile ne doit pas
 * coûter un temps quadratique (vérifié à la longueur maximale balayée dans redact.test.ts).
 * Les seuils épargnent ce qui sert à déboguer : uid (28 caractères), id Firestore (20), id Mux (35 dans mux.test.ts), UUID, codes d'erreur.
 */
const TEXT_RULES: readonly (readonly [RegExp, string])[] = [
  [/\bBearer\s+[\w.~+/=-]+/gi, `Bearer ${MASK}`],
  // Lien d'action Firebase (`…/action?mode=resetPassword&oobCode=…&apiKey=…`) : le lien reste lisible, pas utilisable.
  [new RegExp(`((?:${SENSITIVE})[\\w-]{0,20}=)[^&\\s"'<>]+`, "gi"), `$1${MASK}`],
  // Jeton d'enregistrement FCM : `<id d'installation>:APA91b…`.
  [/[\w-]{1,40}:APA91[\w-]+/g, MASK],
  // Adresse e-mail : première lettre et domaine conservés. Le domaine doit finir par des lettres (`paquet@1.2.3` n'en est pas une).
  [/([\w.%+-])[\w.%+-]{0,63}@((?:[\w-]+\.)+[a-z]{2,})/gi, "$1***@$2"],
  // Jeton hexadécimal. Seuil de 32 : la longueur d'une clé d'API Algolia, qu'une erreur de son client peut porter (clé MailerSend :
  // 64 ; jeton de suppression de compte : 96, tous deux pris aussi par la règle des blocs opaques). En dessous restent lisibles
  // l'identifiant de message MailerSend (24) et les segments d'un UUID (12 au plus).
  [/\b[0-9a-f]{32,}\b/gi, MASK],
];

/**
 * Dernière règle : tout autre bloc opaque long (segment de JWT, jeton de forme inconnue). Un oobCode nu (≈ 54 caractères) passe
 * sous le seuil : il n'est écrit que dans un lien, donc pris par la règle des paramètres.
 * Exception : le lien « créer l'index » d'une erreur Firestore (`…/indexes?create_composite=<bloc>`) sort entier — le bloc ne
 * décrit que l'index manquant, et sans lui il faut le reconstituer à la main. Le préfixe est un groupe facultatif de la même
 * expression, pas un lookbehind (`(?<!create_composite=[\w-]*)` : 11 s mesurées sur 200 000 caractères).
 */
const OPAQUE = /(create_composite=)?[\w-]{64,}/g;

function redactText(text: string): string {
  // Coupe AVANT les expressions régulières, sur un séparateur : un secret à cheval sur la coupure ne laisse pas un début trop
  // court pour être reconnu.
  let end = Math.min(text.length, MAX_TEXT);
  if (end < text.length) while (end > 0 && !BREAK.test(text[end - 1])) end--;
  const kept = TEXT_RULES.reduce((out, [pattern, replacement]) => out.replace(pattern, replacement), text.slice(0, end))
    .replace(OPAQUE, (block, indexLink) => (indexLink ? block : MASK));
  return end < text.length ? `${kept}… [${text.length - end} caractères omis]` : kept;
}

/** `config`, `request` et `response` d'une erreur HTTP (gaxios) portent la clé d'API et le corps envoyé : seuls ces cinq champs sortent. */
function errorSummary(error: Error): Record<string, unknown> {
  const summary: Record<string, unknown> = {};
  for (const key of ["name", "message", "code", "status", "stack"]) {
    const field = (error as unknown as Record<string, unknown>)[key];
    if (typeof field === "string") summary[key] = redactText(field);
    else if (typeof field === "number") summary[key] = field;
  }
  return summary;
}

function walk(value: unknown, depth: number, ancestors: readonly object[]): unknown {
  try {
    if (typeof value === "string") return redactText(value);
    if (typeof value !== "object" || value === null) return value;
    if (value instanceof Error) return errorSummary(value);
    if (value instanceof Date) return value.toISOString();
    if (ArrayBuffer.isView(value)) return `[binaire ${value.byteLength} octets]`;
    const fields = value as Record<string, unknown>;
    // Requête Express, ou configuration d'une requête sortante : en-têtes, cookies et corps n'ont rien à faire au journal.
    if (typeof fields.method === "string" && typeof fields.url === "string" && typeof fields.headers === "object") {
      return { method: redactText(fields.method), path: redactText(typeof fields.path === "string" ? fields.path : fields.url.split("?")[0]) };
    }
    if (ancestors.includes(value)) return "[cycle]";
    if (depth >= MAX_DEPTH) return "[profondeur max]";
    const path = [...ancestors, value];
    if (Array.isArray(value)) {
      const items = value.slice(0, MAX_KEYS).map((item) => walk(item, depth + 1, path));
      return value.length > MAX_KEYS ? [...items, `… ${value.length - MAX_KEYS} de plus`] : items;
    }
    const keys = Object.keys(value);
    const copy: Record<string, unknown> = {};
    for (const key of keys.slice(0, MAX_KEYS)) copy[key] = SENSITIVE_KEY.test(key) ? MASK : walk(fields[key], depth + 1, path);
    if (keys.length > MAX_KEYS) copy["…"] = `${keys.length - MAX_KEYS} clés omises`;
    return copy;
  } catch {
    // Accesseur qui lève, Proxy, date invalide : l'objet fautif devient un marqueur, ses voisins sont conservés.
    return FAILED;
  }
}

/** Copie masquée d'une valeur destinée au journal ; l'original n'est jamais modifié. */
export const redact = (value: unknown): unknown => walk(value, 0, []);

/**
 * Arguments d'un appel `logger.*`. Une erreur de premier niveau redevient une instance d'`Error`, réduite à son résumé :
 * `firebase-functions/logger` s'appuie sur `instanceof Error` pour écrire la trace d'origine, et un objet simple en dernière
 * position deviendrait la charge structurée de l'entrée, son `message` écrasé par le texte du journal.
 */
export const redactLogArgs = (args: readonly unknown[]): unknown[] =>
  args.map((arg) => {
    const safe = redact(arg);
    return arg instanceof Error && typeof safe === "object" ? Object.assign(new Error(), { stack: undefined }, safe) : safe;
  });
