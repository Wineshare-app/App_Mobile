"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import {
  collection, doc, getCountFromServer, getDoc, getDocs, limit, orderBy, query, Timestamp, where, type Query,
} from "firebase/firestore";
import {
  ArrowRight, ClipboardCheck, Download, FileText, PartyPopper, Plus, ShieldCheck, Store, Users, Wine,
} from "lucide-react";
import { db } from "@/lib/firebase/client";
import { convertTimestamps } from "@/lib/firebase/timestamps";
import type { WithId } from "@/lib/firebase/hooks";
import type { KybDossier } from "@/lib/kyb";
import { PageHeader } from "@/components/ui/PageHeader";
import { Card, CardBody } from "@/components/ui/Card";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";

interface Stat {
  key: string;
  label: string;
  query: () => Query;
  href?: string;
  icon: typeof Store;
}

const col = (name: string, ...w: ReturnType<typeof where>[]) => () => query(collection(db(), name), ...w);

const SECTIONS: { title: string; stats: Stat[] }[] = [
  {
    title: "À traiter",
    stats: [
      { key: "kybPending", label: "Dossiers KYB en attente", query: col("kyb", where("kybStatus", "==", "PENDING")), href: "/kyb", icon: ShieldCheck },
      { key: "waitlist", label: "Pré-inscriptions pros", query: col("proWaitlist"), href: "/waitlist", icon: ClipboardCheck },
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
      { key: "premium", label: "Premium (abonnés)", query: col("establishments", where("premium", "==", true)), href: "/establishments/premium", icon: Store },
    ],
  },
  {
    title: "Contenu et activité",
    stats: [
      { key: "upcoming", label: "Évènements à venir", query: () => query(collection(db(), "events"), where("startAt", ">=", Timestamp.now())), href: "/events", icon: PartyPopper },
      { key: "articles", label: "Articles du blog", query: col("articles"), href: "/articles", icon: FileText },
      { key: "posts", label: "Publications", query: col("posts"), icon: Users },
    ],
  },
];

const QUICK_ACTIONS = [
  { href: "/establishments/partner/new", label: "Nouvel établissement" },
  { href: "/events/new", label: "Nouvel évènement" },
  { href: "/articles/new", label: "Nouvel article" },
];

type Counts = Record<string, number | "error" | undefined>;

interface AppCounts { client: number; pro: number }
/** Une boutique dans `app_stats/downloads` : totaux, ou message d'erreur quand la fonction planifiée n'a pas pu la lire. */
interface StoreDownloads { total?: AppCounts; error?: string | null }
interface Downloads { android?: StoreDownloads; ios?: StoreDownloads; updatedAt?: Date }

/** Téléchargements des deux applications sur Google Play et l'App Store, mis à jour chaque jour par `syncStoreDownloads`. */
function DownloadsSection({ data }: { data: Downloads | null | undefined }) {
  const stores: { key: "android" | "ios"; label: string }[] = [{ key: "android", label: "Google Play" }, { key: "ios", label: "App Store" }];
  const sum = (key: keyof AppCounts) => stores.reduce((n, s) => n + (data?.[s.key]?.total?.[key] ?? 0), 0);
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
              return (
                <Card key={key}>
                  <CardBody className="flex flex-col gap-3">
                    <div className="flex items-center justify-between">
                      <span className="text-xs text-text-secondary">{label}</span>
                      <Download className="size-4 text-text-muted" />
                    </div>
                    {total ? (
                      <>
                        <span className="font-display text-3xl font-bold text-text">{(total.client + total.pro).toLocaleString("fr-FR")}</span>
                        <span className="text-xs text-text-secondary">WineShare {total.client.toLocaleString("fr-FR")} · Pro {total.pro.toLocaleString("fr-FR")}</span>
                      </>
                    ) : <span className="text-sm text-text-secondary">Indisponible</span>}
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
                <span className="text-xs text-text-secondary">WineShare {sum("client").toLocaleString("fr-FR")} · Pro {sum("pro").toLocaleString("fr-FR")}</span>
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
    return () => { cancelled = true; };
  }, []);

  const pendingCount = counts.kybPending;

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

      {typeof pendingCount === "number" && pendingCount > 0 && (
        <Alert tone="warning">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <span>
              <strong>{pendingCount}</strong> dossier{pendingCount > 1 ? "s" : ""} KYB en attente de décision.
            </span>
            <Link href="/kyb" className="inline-flex items-center gap-1 text-sm font-semibold text-vip underline">
              Examiner <ArrowRight className="size-3.5" />
            </Link>
          </div>
        </Alert>
      )}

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

      {SECTIONS.map((section) => (
        <section key={section.title} className="flex flex-col gap-3">
          <h2 className="text-sm font-semibold uppercase tracking-wide text-text-secondary">{section.title}</h2>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            {section.stats.map((stat) => {
              const value = counts[stat.key];
              const body = (
                <CardBody className="flex flex-col gap-3">
                  <div className="flex items-center justify-between">
                    <span className="text-xs text-text-secondary">{stat.label}</span>
                    <stat.icon className="size-4 text-text-muted" />
                  </div>
                  <div className="flex h-9 items-center">
                    {value === undefined ? <Spinner /> : value === "error" ? <span className="text-sm text-danger">indisponible</span> : <span className="font-display text-3xl font-bold text-text">{value}</span>}
                  </div>
                </CardBody>
              );
              return stat.href ? (
                <Link key={stat.key} href={stat.href}>
                  <Card className="transition-colors hover:border-primary">{body}</Card>
                </Link>
              ) : (
                <Card key={stat.key}>{body}</Card>
              );
            })}
          </div>
        </section>
      ))}

      <DownloadsSection data={downloads} />
    </div>
  );
}
