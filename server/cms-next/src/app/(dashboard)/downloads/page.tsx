"use client";

import { useEffect, useMemo, useState } from "react";
import { doc, getDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { convertTimestamps } from "@/lib/firebase/timestamps";
import { buildSeries, lastDays, perApp, periodTotals, type AppFilter, type DownloadsDoc } from "@/lib/downloads";
import { PageHeader } from "@/components/ui/PageHeader";
import { Card, CardBody } from "@/components/ui/Card";
import { Alert, Spinner } from "@/components/ui/Feedback";
import { AppSplitBar, CumulativeLines, DailyColumns, StoreLegend } from "@/components/ui/DownloadCharts";
import { cn } from "@/lib/cn";

const RANGES = [{ label: "14 jours", days: 14 }, { label: "30 jours", days: 30 }, { label: "90 jours", days: 90 }, { label: "Tout", days: 0 }];
const APPS: { value: AppFilter; label: string }[] = [{ value: "all", label: "Les deux" }, { value: "client", label: "WineShare (amateurs)" }, { value: "pro", label: "WineShare Pro" }];
const fr = (n: number) => n.toLocaleString("fr-FR");

function Tile({ label, value, hint }: { label: string; value: string; hint?: string }) {
  return (
    <Card>
      <CardBody className="flex flex-col gap-1">
        <span className="text-xs text-text-secondary">{label}</span>
        <span className="font-display text-3xl font-bold text-text">{value}</span>
        {hint && <span className="text-xs text-text-secondary">{hint}</span>}
      </CardBody>
    </Card>
  );
}

/** Téléchargements Google Play et App Store : chiffres clés, par jour, cumul, répartition par application, et le détail en tableau. */
export default function DownloadsPage() {
  const [data, setData] = useState<DownloadsDoc | null | undefined>(undefined);
  const [range, setRange] = useState(30);
  const [table, setTable] = useState(false);
  const [app, setApp] = useState<AppFilter>("all");

  useEffect(() => {
    let cancelled = false;
    getDoc(doc(db(), "app_stats", "downloads"))
      .then((snap) => !cancelled && setData(snap.exists() ? (convertTimestamps(snap.data()) as DownloadsDoc) : null))
      .catch(() => !cancelled && setData(null));
    return () => { cancelled = true; };
  }, []);

  const series = useMemo(() => buildSeries(data, app), [data, app]);
  const visible = useMemo(() => lastDays(series, range), [series, range]);
  const split = perApp(data);
  const pick = (c?: { client: number; pro: number }) => (app === "client" ? c?.client : app === "pro" ? c?.pro : (c?.client ?? 0) + (c?.pro ?? 0)) ?? 0;
  const totalIos = pick(data?.ios?.total);
  const totalAndroid = pick(data?.android?.total);
  const week = periodTotals(series, 7);
  const trend = week.previous > 0 ? Math.round(((week.current - week.previous) / week.previous) * 100) : null;
  const maxApp = Math.max(split.client.ios + split.client.android, split.pro.ios + split.pro.android);
  const errors = [{ name: "Google Play", e: data?.android?.error }, { name: "App Store", e: data?.ios?.error }].filter((s) => s.e);

  return (
    <div className="flex max-w-5xl flex-col gap-6">
      <PageHeader
        title="Téléchargements"
        description="Premiers téléchargements des applications WineShare et WineShare Pro, mis à jour chaque matin depuis Google Play et l'App Store."
      />

      {data === undefined && <Spinner />}
      {data === null && <Alert tone="warning">Aucune donnée pour l&apos;instant : la synchronisation quotidienne n&apos;a pas encore tourné.</Alert>}
      {errors.map((s) => <Alert key={s.name} tone="warning"><strong>{s.name}</strong> : {s.e}</Alert>)}

      {data && (
        <>
          <div className="flex flex-wrap items-center gap-2" role="group" aria-label="Application">
            <span className="text-xs text-text-secondary">Application</span>
            {APPS.map((a) => (
              <button key={a.value} type="button" onClick={() => setApp(a.value)} aria-pressed={app === a.value}
                className={cn("rounded-md px-3 py-1.5 text-xs font-medium", app === a.value ? "bg-primary text-white" : "bg-surface-muted text-text-secondary hover:text-text")}>
                {a.label}
              </button>
            ))}
          </div>

          <div className="grid grid-cols-2 gap-4 sm:grid-cols-4">
            <Tile label="Total" value={fr(totalIos + totalAndroid)} hint={data.updatedAt ? `Mis à jour le ${data.updatedAt.toLocaleDateString("fr-FR")}` : undefined} />
            <Tile label="App Store" value={fr(totalIos)} />
            <Tile label="Google Play" value={data.android?.total ? fr(totalAndroid) : "—"} hint={data.android?.total ? undefined : "non configuré"} />
            <Tile label="7 derniers jours" value={fr(week.current)} hint={trend == null ? undefined : `${trend > 0 ? "+" : ""}${trend} % vs 7 jours précédents`} />
          </div>

          <Card>
            <CardBody className="flex flex-col gap-4">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h2 className="font-display text-base font-bold text-text">Téléchargements par jour{app === "all" ? "" : app === "client" ? " · WineShare" : " · WineShare Pro"}</h2>
                <div className="flex flex-wrap items-center gap-4">
                  <StoreLegend />
                  <div className="flex gap-1" role="group" aria-label="Période">
                    {RANGES.map((r) => (
                      <button key={r.days} type="button" onClick={() => setRange(r.days)} aria-pressed={range === r.days}
                        className={cn("rounded-md px-2.5 py-1 text-xs font-medium", range === r.days ? "bg-primary text-white" : "bg-surface-muted text-text-secondary hover:text-text")}>
                        {r.label}
                      </button>
                    ))}
                  </div>
                </div>
              </div>
              {visible.length === 0 ? <p className="text-sm text-text-secondary">Pas encore de données.</p> : <DailyColumns data={visible} />}
            </CardBody>
          </Card>

          <Card>
            <CardBody className="flex flex-col gap-4">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h2 className="font-display text-base font-bold text-text">Cumul depuis le lancement{app === "all" ? "" : app === "client" ? " · WineShare" : " · WineShare Pro"}</h2>
                <StoreLegend />
              </div>
              {series.length === 0 ? <p className="text-sm text-text-secondary">Pas encore de données.</p> : <CumulativeLines data={series} />}
            </CardBody>
          </Card>

          <Card>
            <CardBody className="flex flex-col gap-5">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h2 className="font-display text-base font-bold text-text">Par application</h2>
                <StoreLegend />
              </div>
              <AppSplitBar name="WineShare (amateurs)" ios={split.client.ios} android={split.client.android} max={maxApp} />
              <AppSplitBar name="WineShare Pro (établissements)" ios={split.pro.ios} android={split.pro.android} max={maxApp} />
            </CardBody>
          </Card>

          <section className="flex flex-col gap-3">
            <button type="button" onClick={() => setTable((t) => !t)} aria-expanded={table} className="self-start text-sm font-semibold text-primary-dark underline">
              {table ? "Masquer le détail jour par jour" : "Afficher le détail jour par jour"}
            </button>
            {table && (
              <Card>
                <div className="max-h-96 overflow-auto">
                  <table className="w-full text-left text-sm">
                    <thead className="sticky top-0 bg-surface-muted text-xs text-text-secondary">
                      <tr><th className="px-4 py-2">Jour</th><th className="px-4 py-2 text-right">App Store</th><th className="px-4 py-2 text-right">Google Play</th><th className="px-4 py-2 text-right">Total</th><th className="px-4 py-2 text-right">Cumul</th></tr>
                    </thead>
                    <tbody>
                      {[...series].reverse().map((p) => (
                        <tr key={p.date} className="border-t border-border">
                          <td className="px-4 py-2">{new Date(`${p.date}T00:00:00Z`).toLocaleDateString("fr-FR", { timeZone: "UTC" })}</td>
                          <td className="px-4 py-2 text-right">{fr(p.ios)}</td>
                          <td className="px-4 py-2 text-right">{fr(p.android)}</td>
                          <td className="px-4 py-2 text-right font-semibold">{fr(p.total)}</td>
                          <td className="px-4 py-2 text-right text-text-secondary">{fr(p.cumulative)}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </Card>
            )}
          </section>
        </>
      )}
    </div>
  );
}
