"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import {
  collection, doc, getCountFromServer, getDoc, getDocs, limit, orderBy, query, Timestamp, where, type Query,
} from "firebase/firestore";
import {
  ArrowRight, Camera, CheckCircle2, ClipboardCheck, Download, FileText, MapPinOff, PartyPopper, Plus, ShieldCheck, Store, TrendingDown, TrendingUp, Users, Wine,
} from "lucide-react";
import { db } from "@/lib/firebase/client";
import { convertTimestamps } from "@/lib/firebase/timestamps";
import { buildSeries, periodTotals, type DownloadsDoc as Downloads } from "@/lib/downloads";
import type { WithId } from "@/lib/firebase/hooks";
import type { KybDossier } from "@/lib/kyb";
import type { Establishment } from "@/lib/establishments";
import { PageHeader } from "@/components/ui/PageHeader";
import { Card, CardBody } from "@/components/ui/Card";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";
import { Sparkline, STORE_COLORS } from "@/components/ui/DownloadCharts";
import { cn } from "@/lib/cn";

interface Stat {
  key: string;
  label: string;
  query: () => Query;
  href?: string;
  icon: typeof Store;
  /** Carte "À traiter" (p-ex. KYB en attente) : traitement visuel par urgence plutôt qu'un simple compteur neutre. */
  attention?: boolean;
  /** Teinte ponctuelle sur l'icône pour UNE carte qui porte une signification propre (l'or du Premium dans l'app) —
   * pas une couleur par section, qui ferait de chaque carte un signal et noierait les vraies alertes. */
  accent?: "gold";
}

const col = (name: string, ...w: ReturnType<typeof where>[]) => () => query(collection(db(), name), ...w);

const SECTIONS: { title: string; stats: Stat[] }[] = [
  {
    title: "À traiter",
    stats: [
      { key: "kybPending", label: "Dossiers KYB en attente", query: col("kyb", where("kybStatus", "==", "PENDING")), href: "/kyb", icon: ShieldCheck, attention: true },
      { key: "waitlist", label: "Pré-inscriptions pros", query: col("proWaitlist"), href: "/waitlist", icon: ClipboardCheck, attention: true },
    ],
  },
  {
    title: "Comptes",
    stats: [
      { key: "users", label: "Comptes", query: col("users"), href: "/users", icon: Users },
      { key: "clients", label: "Utilisateurs", query: col("users", where("userType", "==", "client")), href: "/users", icon: Users },
      { key: "pros", label: "Professionnels", query: col("users", where("userType", "==", "pro")), href: "/users", icon: Users },
    ],
  },
  {
    title: "Établissements",
    stats: [
      { key: "establishments", label: "Établissements", query: col("establishments"), href: "/establishments/all", icon: Store },
      { key: "partners", label: "Partenaires", query: col("establishments", where("partner", "==", true)), href: "/establishments/partner", icon: Wine },
      { key: "premium", label: "Premium (abonnés)", query: col("establishments", where("premium", "==", true)), href: "/establishments/premium", icon: Store, accent: "gold" },
    ],
  },
  {
    title: "Contenu et activité",
    stats: [
      { key: "upcoming", label: "Évènements à venir", query: () => query(collection(db(), "events"), where("startAt", ">=", Timestamp.now())), href: "/events", icon: PartyPopper },
      { key: "articles", label: "Articles du blog", query: col("articles"), href: "/articles", icon: FileText },
      { key: "posts", label: "Publications", query: col("posts"), icon: Camera },
    ],
  },
];

const QUICK_ACTIONS = [
  { href: "/establishments/partner/new", label: "Nouvel établissement" },
  { href: "/events/new", label: "Nouvel évènement" },
  { href: "/articles/new", label: "Nouvel article" },
];

type Counts = Record<string, number | "error" | undefined>;

/** Classes litérales (pour le scan Tailwind) selon le nombre de cartes d'une section. */
const GRID_COLS: Record<number, string> = { 2: "sm:grid-cols-2", 3: "sm:grid-cols-3", 4: "sm:grid-cols-2 lg:grid-cols-4" };

type LocatedShare = { total: number; located: number } | "error" | undefined;

/**
 * Part des dégustations publiées avec un lieu identifié (établissement ou salon) — l'indicateur que la fiche de
 * spec « Parcours de publication » demande de suivre, objectif 40 %, alerte sous 30 %. Jamais affiché nulle part
 * dans le BO jusqu'ici : ni ce calcul ni ces seuils n'existaient en dehors du document.
 */
function LocatedShareCard({ data }: { data: LocatedShare }) {
  const pct = data && data !== "error" && data.total > 0 ? Math.round((data.located / data.total) * 100) : null;
  const tone = pct === null ? "muted" : pct >= 40 ? "good" : pct >= 30 ? "muted" : "warn";
  const toneClass = { good: "text-badge-green", muted: "text-text", warn: "text-vip" }[tone];
  return (
    <Card className={cn(tone === "warn" && "border-vip/50 bg-vip-light/20")}>
      <CardBody className="flex flex-col gap-3">
        <div className="flex items-center justify-between">
          <span className="text-xs text-text-secondary">Dégustations avec un lieu</span>
          <MapPinOff className={cn("size-4", tone === "warn" ? "text-vip" : "text-text-muted")} />
        </div>
        <div className="flex h-9 items-center">
          {data === undefined ? <Spinner /> : data === "error" ? <span className="text-sm text-danger">indisponible</span> : (
            <span className={cn("font-display text-3xl font-bold", toneClass)}>{pct === null ? "—" : `${pct}%`}</span>
          )}
        </div>
        {data && data !== "error" && (
          <span className="text-xs text-text-secondary">{data.located.toLocaleString("fr-FR")} / {data.total.toLocaleString("fr-FR")} publications · objectif 40 %</span>
        )}
      </CardBody>
    </Card>
  );
}

/** Fiche non revendiquée (pas de `ownerUid`, pas partenaire) avec au moins une dégustation — la cible de la prospection pros. */
function UnclaimedSection({ data }: { data: (Establishment & WithId)[] | undefined }) {
  if (data !== undefined && data.length === 0) return null;
  return (
    <section className="flex flex-col gap-3">
      <h2 className="text-sm font-semibold uppercase tracking-wide text-text-secondary">Fiches non revendiquées à prospecter</h2>
      {data === undefined ? <Spinner /> : (
        <Card>
          {data.map((est, i) => (
            <Link
              key={est.id}
              href={`/establishments/all/${est.id}`}
              className={`flex items-center justify-between gap-3 px-5 py-3 hover:bg-surface-muted ${i > 0 ? "border-t border-border" : ""}`}
            >
              <div className="flex flex-col">
                <span className="text-sm font-medium text-text">{est.name}</span>
                <span className="text-xs text-text-secondary">{[est.type, est.city].filter(Boolean).join(" · ") || "—"}</span>
              </div>
              <span className="rounded-chip bg-surface-muted px-2.5 py-1 text-xs font-semibold text-text-secondary">
                {est.reviewsCount} dégustation{(est.reviewsCount ?? 0) > 1 ? "s" : ""}
              </span>
            </Link>
          ))}
        </Card>
      )}
    </section>
  );
}

/** Carte d'une section "normale" : neutre, l'or du Premium mis à part (voir [Stat.accent]). */
function CountCard({ stat, value }: { stat: Stat; value: number | "error" | undefined }) {
  const gold = stat.accent === "gold";
  const body = (
    <CardBody className="flex flex-col gap-3">
      <div className="flex items-center justify-between">
        <span className="text-xs text-text-secondary">{stat.label}</span>
        <stat.icon className={cn("size-4", gold ? "text-badge-gold" : "text-text-muted")} />
      </div>
      <div className="flex h-9 items-center">
        {value === undefined ? <Spinner /> : value === "error" ? <span className="text-sm text-danger">indisponible</span> : (
          <span className={cn("font-display text-3xl font-bold", gold ? "text-badge-gold" : "text-text")}>{value.toLocaleString("fr-FR")}</span>
        )}
      </div>
    </CardBody>
  );
  return stat.href ? (
    <Link href={stat.href}>
      <Card className={cn("transition-colors hover:border-primary", gold && "border-badge-gold/30")}>{body}</Card>
    </Link>
  ) : <Card className={cn(gold && "border-badge-gold/30")}>{body}</Card>;
}

/**
 * Carte "À traiter" : l'état se lit dans la forme, pas seulement le chiffre — doré et bordé tant qu'il reste quelque
 * chose à faire, vert et discret une fois à zéro. Le compteur seul ne distinguait pas "0 en attente" de "ça charge".
 */
function AttentionCard({ stat, value }: { stat: Stat; value: number | "error" | undefined }) {
  const pending = typeof value === "number" && value > 0;
  const clear = value === 0;
  const body = (
    <CardBody className="flex flex-col gap-3">
      <div className="flex items-center justify-between">
        <span className="text-xs text-text-secondary">{stat.label}</span>
        {clear ? <CheckCircle2 className="size-4 text-badge-green" /> : <stat.icon className={cn("size-4", pending ? "text-vip" : "text-text-muted")} />}
      </div>
      <div className="flex h-9 items-center justify-between">
        {value === undefined ? <Spinner /> : value === "error" ? <span className="text-sm text-danger">indisponible</span> : (
          <span className={cn("font-display text-3xl font-bold", pending ? "text-vip" : "text-text")}>{value.toLocaleString("fr-FR")}</span>
        )}
        {pending && <span className="rounded-chip bg-vip-light px-2.5 py-1 text-xs font-semibold text-vip">À traiter</span>}
        {clear && <span className="text-xs font-medium text-badge-green">à jour</span>}
      </div>
    </CardBody>
  );
  return (
    <Link href={stat.href ?? "#"}>
      <Card className={cn("transition-colors", pending ? "border-vip/50 bg-vip-light/30 hover:border-vip" : "hover:border-primary")}>{body}</Card>
    </Link>
  );
}

/** Téléchargements des deux applications sur Google Play et l'App Store, mis à jour chaque jour par `syncStoreDownloads`. */
function DownloadsSection({ data }: { data: Downloads | null | undefined }) {
  const stores: { key: "android" | "ios"; label: string }[] = [{ key: "android", label: "Google Play" }, { key: "ios", label: "App Store" }];
  const sum = (key: "client" | "pro") => stores.reduce((n, s) => n + (data?.[s.key]?.total?.[key] ?? 0), 0);
  const totalSeries = buildSeries(data, "all");
  const totalTrend = totalSeries.length >= 14 ? periodTotals(totalSeries, 7) : null;
  const trendPct = totalTrend && totalTrend.previous > 0 ? Math.round(((totalTrend.current - totalTrend.previous) / totalTrend.previous) * 100) : null;
  return (
    <section className="flex flex-col gap-3">
      <div className="flex items-center justify-between">
        <h2 className="text-sm font-semibold uppercase tracking-wide text-text-secondary">Téléchargements</h2>
        <Link href="/downloads" className="inline-flex items-center gap-1 text-sm font-semibold text-primary-dark underline">Graphiques <ArrowRight className="size-3.5" /></Link>
      </div>
      {data === undefined ? <Spinner /> : data === null ? (
        <Alert tone="warning">Aucune donnée pour l&apos;instant : la synchronisation quotidienne n&apos;a pas encore tourné ou n&apos;est pas configurée.</Alert>
      ) : (
        <>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            {stores.map(({ key, label }) => {
              const store = data[key];
              const total = store?.total;
              const series = buildSeries(data, "all").slice(-14).map((p) => (key === "android" ? p.android : p.ios));
              return (
                <Card key={key}>
                  <CardBody className="flex flex-col gap-3">
                    <div className="flex items-center justify-between">
                      <span className="text-xs text-text-secondary">{label}</span>
                      <Download className="size-4 text-text-muted" />
                    </div>
                    <div className="flex items-end justify-between gap-3">
                      {total ? (
                        <div className="flex flex-col">
                          <span className="font-display text-3xl font-bold text-text">{(total.client + total.pro).toLocaleString("fr-FR")}</span>
                          <span className="text-xs text-text-secondary">WineShare {total.client.toLocaleString("fr-FR")} · Pro {total.pro.toLocaleString("fr-FR")}</span>
                        </div>
                      ) : <span className="text-sm text-text-secondary">Indisponible</span>}
                      {series.some((v) => v > 0) && <Sparkline values={series} color={STORE_COLORS[key]} />}
                    </div>
                    {store?.error && <span className="text-xs text-danger">{store.error}</span>}
                  </CardBody>
                </Card>
              );
            })}
            <Card>
              <CardBody className="flex flex-col gap-3">
                <div className="flex items-center justify-between">
                  <span className="text-xs text-text-secondary">Total des boutiques</span>
                  <Download className="size-4 text-text-muted" />
                </div>
                <span className="font-display text-3xl font-bold text-text">{(sum("client") + sum("pro")).toLocaleString("fr-FR")}</span>
                <div className="flex items-center justify-between gap-2">
                  <span className="text-xs text-text-secondary">WineShare {sum("client").toLocaleString("fr-FR")} · Pro {sum("pro").toLocaleString("fr-FR")}</span>
                  {trendPct !== null && (
                    <span className={cn("inline-flex items-center gap-1 text-xs font-semibold", trendPct >= 0 ? "text-badge-green" : "text-danger")}>
                      {trendPct >= 0 ? <TrendingUp className="size-3.5" /> : <TrendingDown className="size-3.5" />}
                      {trendPct >= 0 ? "+" : ""}{trendPct}% / 7j
                    </span>
                  )}
                </div>
              </CardBody>
            </Card>
          </div>
          {data.updatedAt && <span className="text-xs text-text-muted">Mis à jour le {data.updatedAt.toLocaleDateString("fr-FR")} à {data.updatedAt.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" })}</span>}
        </>
      )}
    </section>
  );
}

/** Page d'accueil du back-office : ce qui attend une décision en tête, puis les chiffres clés, chacun mène à sa liste. */
export default function Dashboard() {
  const [counts, setCounts] = useState<Counts>({});
  const [pendingKyb, setPendingKyb] = useState<(KybDossier & WithId)[] | undefined>(undefined);
  const [downloads, setDownloads] = useState<Downloads | null | undefined>(undefined);
  const [locatedShare, setLocatedShare] = useState<LocatedShare>(undefined);
  const [topUnclaimed, setTopUnclaimed] = useState<(Establishment & WithId)[] | undefined>(undefined);

  useEffect(() => {
    let cancelled = false;
    for (const { key, query: build } of SECTIONS.flatMap((s) => s.stats)) {
      getCountFromServer(build())
        .then((snap) => !cancelled && setCounts((c) => ({ ...c, [key]: snap.data().count })))
        .catch((e) => {
          console.error(`tableau de bord : ${key}`, e);
          if (!cancelled) setCounts((c) => ({ ...c, [key]: "error" }));
        });
    }
    getDocs(query(collection(db(), "kyb"), where("kybStatus", "==", "PENDING"), orderBy("submittedAt", "asc"), limit(5)))
      .then((snap) => !cancelled && setPendingKyb(snap.docs.map((d) => ({ ...convertTimestamps(d.data()), id: d.id }) as KybDossier & WithId)))
      .catch(() => !cancelled && setPendingKyb([]));
    getDoc(doc(db(), "app_stats", "downloads"))
      .then((snap) => !cancelled && setDownloads(snap.exists() ? (convertTimestamps(snap.data()) as Downloads) : null))
      .catch(() => !cancelled && setDownloads(null));

    // Part des dégustations avec un lieu : sans lieu = « à la maison » et « sans lieu » partagent les deux mêmes
    // champs vides (establishmentId '', salonId null) — pas besoin d'un OR entre deux champs différents.
    Promise.all([
      getCountFromServer(query(collection(db(), "posts"))),
      getCountFromServer(query(collection(db(), "posts"), where("establishmentId", "==", ""), where("salonId", "==", null))),
    ])
      .then(([totalSnap, homeOrNoneSnap]) => {
        if (cancelled) return;
        const total = totalSnap.data().count;
        setLocatedShare({ total, located: total - homeOrNoneSnap.data().count });
      })
      .catch((e) => {
        console.error("tableau de bord : part avec lieu", e);
        if (!cancelled) setLocatedShare("error");
      });

    // `ownerUid` est omis (jamais écrit) sur une fiche jamais revendiquée : un filtre serveur dessus manquerait ces
    // documents (Firestore ne matche `== null` que si le champ existe). On trie par avis côté serveur puis on filtre
    // les fiches revendiquées/partenaires côté client, sur un lot assez large pour que 5 non revendiquées y tiennent.
    getDocs(query(collection(db(), "establishments"), orderBy("reviewsCount", "desc"), limit(40)))
      .then((snap) => {
        if (cancelled) return;
        const rows = snap.docs.map((d) => ({ ...(d.data() as Establishment), id: d.id }));
        setTopUnclaimed(rows.filter((e) => !e.ownerUid && !e.partner && (e.reviewsCount ?? 0) > 0).slice(0, 5));
      })
      .catch((e) => {
        console.error("tableau de bord : fiches non revendiquées", e);
        if (!cancelled) setTopUnclaimed([]);
      });

    return () => { cancelled = true; };
  }, []);

  return (
    <div className="flex max-w-5xl flex-col gap-8">
      <PageHeader
        title="Tableau de bord"
        actions={QUICK_ACTIONS.map((a) => (
          <Link key={a.href} href={a.href}>
            <Button variant="secondary" size="sm"><Plus className="size-4" /> {a.label}</Button>
          </Link>
        ))}
      />

      {pendingKyb !== undefined && pendingKyb.length > 0 && (
        <section className="flex flex-col gap-3">
          <h2 className="text-sm font-semibold uppercase tracking-wide text-text-secondary">Dossiers KYB les plus anciens en attente</h2>
          <Card>
            {pendingKyb.map((dossier, i) => (
              <Link
                key={dossier.id}
                href={`/kyb/${dossier.id}`}
                className={`flex items-center justify-between gap-3 px-5 py-3 hover:bg-surface-muted ${i > 0 ? "border-t border-border" : ""}`}
              >
                <div className="flex flex-col">
                  <span className="text-sm font-medium text-text">{dossier.companyName || "Dossier sans raison sociale"}</span>
                  <span className="text-xs text-text-secondary">
                    {[dossier.firstName, dossier.lastName].filter(Boolean).join(" ") || "—"}
                    {dossier.submittedAt && ` · soumis le ${dossier.submittedAt.toLocaleDateString("fr-FR")}`}
                  </span>
                </div>
                <ArrowRight className="size-4 text-text-muted" />
              </Link>
            ))}
          </Card>
        </section>
      )}

      <UnclaimedSection data={topUnclaimed} />

      {SECTIONS.map((section) => {
        const located = section.title === "Contenu et activité";
        return (
          <section key={section.title} className="flex flex-col gap-3">
            <h2 className="text-sm font-semibold uppercase tracking-wide text-text-secondary">{section.title}</h2>
            <div className={cn("grid grid-cols-1 gap-4", GRID_COLS[section.stats.length + (located ? 1 : 0)] ?? "sm:grid-cols-3")}>
              {section.stats.map((stat) => {
                const value = counts[stat.key];
                return stat.attention ? <AttentionCard key={stat.key} stat={stat} value={value} /> : <CountCard key={stat.key} stat={stat} value={value} />;
              })}
              {located && <LocatedShareCard data={locatedShare} />}
            </div>
          </section>
        );
      })}

      <DownloadsSection data={downloads} />
    </div>
  );
}
