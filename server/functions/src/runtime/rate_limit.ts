import { createHash } from "node:crypto";
import { isIP } from "node:net";
import { firestore } from "firebase-admin";
import { type CallableRequest, HttpsError, logger, type Request } from "./firebase";
import { type HttpHandler } from "./v2";

/**
 * Limite de débit des fonctions exposées (appelables et HTTP) : firebase-functions n'en fournit aucune (`maxInstances` et
 * `concurrency` bornent la capacité, pas un appelant). Fenêtre fixe d'une minute, un compteur Firestore par fonction et par
 * appelant dans `rate_limits` — collection sans règle, donc lisible et inscriptible par l'Admin SDK seul.
 * Un premier comptage en mémoire de l'instance (`limiter`) refuse avant Firestore l'appelant qui y a déjà atteint son plafond :
 * en dessous, chaque appel coûte une lecture, plus une écriture tant que le compteur Firestore n'est pas au plafond.
 */

/** Durée de la fenêtre. */
export const WINDOW_MS = 60_000;

/**
 * Plafonds par minute : appelant connecté (clé = uid), sinon adresse IP.
 * `uid` absent = fonction ouverte sans connexion : TOUJOURS comptée par adresse IP, même pour un appelant connecté — sinon
 * chaque compte jetable créé à la volée lui apporterait un compteur neuf.
 */
export interface Limits {
  uid?: number;
  ip: number;
}

/** Cible de la checklist sécurité interne. Tout autre plafond se justifie par écrit là où il est câblé. */
export const DEFAULT_LIMITS: Limits = { uid: 10, ip: 10 };

export interface Counter {
  /** Début de la minute comptée (ms, aligné sur l'horloge). */
  windowStart: number;
  count: number;
}

/**
 * Décision pure sur le compteur LU. Absent, d'une minute passée ou illisible : on repart de zéro.
 * @returns le compteur à écrire si l'appel passe, null au-delà du plafond (rien à écrire).
 * Fenêtre fixe d'une minute (`WINDOW_MS`).
 */
export function decide(stored: Partial<Counter> | undefined, nowMs: number, limit: number): Counter | null {
  const windowStart = nowMs - (nowMs % WINDOW_MS);
  const count = stored?.windowStart === windowStart && typeof stored.count === "number" ? stored.count : 0;
  return count < limit ? { windowStart, count: count + 1 } : null;
}

/**
 * Adresse du client pour la clé de débit ; seule fonction à la choisir.
 * `request.ip` ne convient pas : avec `trust proxy` (actif dans l'émulateur et dans le functions-framework public) c'est la
 * PREMIÈRE entrée de X-Forwarded-For, que l'appelant écrit lui-même — il changerait de compteur à chaque requête.
 * Pour une invocation directe de la fonction (ni Hosting ni load balancer devant), le frontal Google AJOUTE l'adresse qu'il voit
 * en fin d'en-tête ; la dernière entrée est la seule que l'appelant ne choisit pas.
 * CONTRÔLÉ en production le 30/11/2026, en IPv4 et en IPv6 : `emailIsAlreadyUsed` appelée sans connexion, une fois avec un en-tête
 * `X-Forwarded-For: 1.2.3.4` forgé puis une fois sans, n'a créé qu'UN document `rate_limits` « emailIsAlreadyUsed_ip_… », compté 2,
 * dont l'identifiant est `hashIp` de l'adresse publique de l'appelant (de son préfixe /64 en IPv6).
 * Si un proxy s'intercale un jour, c'est SON adresse qui prend la dernière place et tous les appelants partagent un compteur :
 * viser alors l'avant-dernière entrée — la ligne `fromFrontend` ci-dessous, rien d'autre — et refaire ce contrôle. Deux documents
 * pour un même appelant voudraient dire que le frontal n'ajoute plus rien à un en-tête déjà présent : l'appelant choisirait sa clé.
 * Sources lues à la relecture du 30/11/2026, avant ce contrôle, aucune ne tranchait : la page officielle des en-têtes de requête
 * (https://docs.cloud.google.com/functions/docs/reference/headers) ne décrit que la première entrée (« generally the IP of the
 * client ») et ne dit rien d'une valeur envoyée par le client ; celle du load balancer
 * (https://docs.cloud.google.com/load-balancing/docs/https) donne `[valeur fournie,]adresse du client,adresse du load balancer` ;
 * la seule mesure trouvée, d'un tiers, sur un appel direct à Cloud Run
 * (https://discuss.google.dev/t/cloud-run-which-client-ip-can-i-safely-use-for-rate-limiting/409611), va dans le sens de
 * l'hypothèse : valeurs fournies conservées devant, adresse observée en dernier.
 * Adresse inconnue : "" (ces appelants partagent un même compteur, plutôt que d'en être dispensés).
 */
export function clientIp(request: Request): string {
  const forwarded = (request.get("x-forwarded-for") ?? "")
    .split(",")
    .map((entry) => entry.trim())
    .filter(Boolean);
  const fromFrontend: string | undefined = forwarded[forwarded.length - 1];
  return keyAddress(fromFrontend ?? request.socket?.remoteAddress ?? "");
}

/**
 * L'adresse telle qu'elle sert de clé. IPv4 : inchangée. IPv6 : réduite à son préfixe /64 — un abonné (box, mobile, VPS) dispose
 * du /64 entier, il changerait d'adresse, donc de compteur, à chaque requête. Identifiant de zone (`%eth0`) retiré ; la forme
 * `::ffff:a.b.c.d` (IPv4 vue par une socket IPv6) vaut l'IPv4. Ce qui n'est pas une adresse sort inchangé.
 * Le /64 correspond à un abonné dans le cas courant.
 */
function keyAddress(address: string): string {
  const bare = address.split("%")[0];
  const mapped = /^::ffff:(\d+\.\d+\.\d+\.\d+)$/i.exec(bare);
  if (mapped) return mapped[1];
  if (isIP(bare) !== 6) return address;
  const [head, tail] = bare.split("::");
  const before = head ? head.split(":") : [];
  const after = tail ? tail.split(":") : [];
  // `::` tient la place des groupes nuls manquants ; une fin en notation IPv4 (`64:ff9b::1.2.3.4`) compte pour deux groupes.
  const zeros = tail === undefined ? 0 : 8 - before.length - after.length - (tail.includes(".") ? 1 : 0);
  const prefix = [...before, ...Array<string>(zeros).fill("0"), ...after].slice(0, 4);
  return `${prefix.map((group) => parseInt(group, 16).toString(16)).join(":")}::/64`;
}

/**
 * L'adresse IP ne s'écrit jamais en clair (identifiant de document, journal) : SHA-256 tronqué à 128 bits.
 * Pseudonymisation : aucune adresse lisible dans la console ni dans un export.
 */
export const hashIp = (ip: string): string => createHash("sha256").update(ip).digest("hex").slice(0, 32);

/** Codes gRPC d'une écriture conditionnelle perdue : document disparu entre-temps (TTL) = 5, déjà créé = 6, modifié depuis la lecture = 9. */
const LOST_RACE = [5, 6, 9];
const MAX_ATTEMPTS = 5;

/**
 * Compte un appel sur le document `ref` : true s'il passe, false au-delà de `limit`.
 * Lecture, décision, écriture CONDITIONNELLE : l'écriture n'aboutit que si le document n'a pas changé depuis la lecture
 * (`create` s'il n'existait pas, `update` sous précondition `lastUpdateTime` sinon) — deux appels simultanés ne se comptent
 * jamais pour un seul. Le perdant relit et rejoue, 5 fois au plus, puis est refusé : au-delà de 5 appels strictement
 * simultanés du même appelant sur la même fonction, c'est une rafale.
 * Pas de `runTransaction` : côté serveur elle verrouille le document lu, deux appels simultanés du même appelant s'attendent
 * puis sont rejoués avec un recul d'une seconde et plus. Mesuré sur l'émulateur (pas en production) : 3 s pour 2 appels
 * simultanés et 12 s pour 50, contre 15 ms et 170 ms ici — et une attente aussi longue ne se distinguerait plus d'une panne.
 * `expireAt` (fin de la minute) porte la politique TTL de la collection : sans elle les documents restent, inertes
 * (un compteur d'une minute passée est ignoré par `decide`), un par fonction et par appelant.
 */
export async function consumeAt(ref: firestore.DocumentReference, limit: number, now: () => number = Date.now): Promise<boolean> {
  for (let attempt = 0; attempt < MAX_ATTEMPTS; attempt++) {
    const snap = await ref.get();
    const next = decide(snap.data(), now(), limit);
    if (next == null) return false;
    const data = { ...next, expireAt: new Date(next.windowStart + WINDOW_MS) };
    try {
      await (snap.exists ? ref.update(data, { lastUpdateTime: snap.updateTime }) : ref.create(data));
      return true;
    } catch (e) {
      if (!LOST_RACE.includes((e as { code?: number } | null)?.code ?? -1)) throw e;
    }
  }
  return false;
}

/** Compte un appel sur le compteur `docId` : true s'il passe, false au-delà de `limit`. */
export type Consume = (docId: string, limit: number) => Promise<boolean>;

const consumeInFirestore: Consume = (docId, limit) => consumeAt(firestore().collection("rate_limits").doc(docId), limit);

/**
 * Attente maximale du compteur. Firestore injoignable ne rend son erreur qu'après ses propres réessais : 43 s mesurées pour
 * une lecture sur un port fermé, presque le délai d'une fonction (60 s par défaut). Large devant le premier appel d'une
 * instance froide (chargement du client, ouverture du canal).
 */
const COUNTER_TIMEOUT_MS = 5000;

/** Taille maximale de la table en mémoire d'une instance : pleine, elle pèse environ 2 Mo (mesuré, clés de 70 caractères). */
export const MAX_LOCAL_KEYS = 10_000;

/** Les deux enveloppes, sur un compteur et une horloge injectés (tests sans Firestore). */
export function limiter(consume: Consume, timeoutMs: number = COUNTER_TIMEOUT_MS, now: () => number = Date.now) {
  let localWindow = 0;
  const local = new Map<string, number>();

  /**
   * Premier comptage, en mémoire de l'instance : nombre d'appels de la minute en cours déjà présentés au compteur Firestore, par
   * clé. Au plafond, false : l'appel est refusé sans aucun accès à Firestore. Sans lui, la rafale d'un seul appelant suffisait à
   * rendre le compteur muet (au-delà de quelques centaines d'appels simultanés sur son document, mesuré sur l'émulateur), et un
   * compteur muet laisse passer : tout passait. Avec lui, une instance ne présente jamais plus de `limit` appels par clé et par
   * minute, que Firestore réponde, tarde ou soit en panne.
   * Il ne fait que refuser plus tôt : entre instances, le compteur Firestore reste la référence.
   * La table est vidée au changement de minute.
   * Un appel présenté compte dans la table, que Firestore l'accepte ou non.
   * Table pleine (`MAX_LOCAL_KEYS` clés) : elle est vidée, et le compteur Firestore continue de compter.
   */
  function countLocally(docId: string, limit: number): boolean {
    const nowMs = now();
    const windowStart = nowMs - (nowMs % WINDOW_MS);
    if (windowStart !== localWindow) {
      local.clear();
      localWindow = windowStart;
    }
    const count = local.get(docId) ?? 0;
    if (count >= limit) return false;
    if (count === 0 && local.size >= MAX_LOCAL_KEYS) local.clear();
    local.set(docId, count + 1);
    return true;
  }

  /**
   * true si l'appel passe. Le refus est journalisé : fonction et type de clé, jamais l'adresse ni la charge utile.
   * Panne du compteur (erreur de Firestore, ou pas de réponse en `timeoutMs`) : l'appel passe et l'erreur se journalise, pour
   * qu'une panne de Firestore ne ferme ni l'inscription ni la connexion. Le comptage en mémoire continue de s'appliquer : `limit`
   * appels par clé, par minute et par instance.
   */
  async function allowed(fn: string, type: keyof Limits, key: string, limit: number): Promise<boolean> {
    const docId = `${fn}_${type}_${key}`;
    let timer: ReturnType<typeof setTimeout> | undefined;
    try {
      if (countLocally(docId, limit)) {
        const silent = new Promise<never>((_, reject) => {
          timer = setTimeout(() => reject(new Error(`compteur sans réponse après ${timeoutMs} ms`)), timeoutMs);
        });
        if (await Promise.race([consume(docId, limit), silent])) return true;
      }
    } catch (e) {
      logger.error(`[débit] ${fn} : compteur indisponible, appel laissé passer`, e);
      return true;
    } finally {
      clearTimeout(timer);
    }
    logger.warn(`[débit] ${fn} refusé : plafond de ${limit} par minute atteint`, { cle: type });
    return false;
  }

  return {
    /**
     * Enveloppe d'un appelable (`callableAdapter` ou `ownerCallableAdapter`) : compte l'appel AVANT le garde et le handler.
     * Clé : l'uid si l'appelant est connecté et que `limits` porte un plafond par uid, sinon son adresse IP.
     * Au-delà du plafond, l'erreur est LEVÉE : un `false` ou un `{ error }` renvoyé serait lu par les apps comme une réponse
     * (« adresse libre » pour `emailIsAlreadyUsed`), et `{ error }` serait de toute façon réduit par `sanitizeCallableResult`.
     */
    callable:
      <TData, TResult>(fn: string, run: (request: CallableRequest<TData>) => Promise<TResult>, limits: Limits = DEFAULT_LIMITS) =>
      async (request: CallableRequest<TData>): Promise<TResult> => {
        const uid = request.auth?.uid;
        const passes =
          uid != null && limits.uid != null
            ? allowed(fn, "uid", uid, limits.uid)
            : allowed(fn, "ip", hashIp(clientIp(request.rawRequest)), limits.ip);
        if (!(await passes)) {
          throw new HttpsError("resource-exhausted", "Trop de demandes. Réessayez dans une minute.");
        }
        return run(request);
      },
    /**
     * Enveloppe d'un endpoint HTTP, par adresse IP, au plafond par défaut : 429 AVANT d'appeler le handler — ceux de la landing
     * répondent 200 dès leur première ligne, une limite posée dedans ne pourrait plus rien refuser.
     */
    request:
      (fn: string, run: HttpHandler): HttpHandler =>
      async (request, response) => {
        if (!(await allowed(fn, "ip", hashIp(clientIp(request)), DEFAULT_LIMITS.ip))) {
          response.status(429).set("Retry-After", "60").send({ error: "too many requests" });
          return;
        }
        await run(request, response);
      },
  };
}

export const { callable: limitCallable, request: limitRequest } = limiter(consumeInFirestore);
