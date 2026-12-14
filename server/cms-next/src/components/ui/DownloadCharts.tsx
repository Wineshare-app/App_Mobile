"use client";

import { useState } from "react";
import type { DayPoint } from "@/lib/downloads";

/** Série de la boutique : hues 1 et 2 de la palette catégorielle validée (écart de couleur, daltonisme compris). */
export const STORE_COLORS = { ios: "#257de0", android: "#f47230" } as const;
export const STORE_LABELS = { ios: "App Store", android: "Google Play" } as const;

const W = 720;
const H = 260;
const M = { top: 12, right: 12, bottom: 28, left: 36 };
const innerW = W - M.left - M.right;
const innerH = H - M.top - M.bottom;
const dayLabel = (d: string) => new Date(`${d}T00:00:00Z`).toLocaleDateString("fr-FR", { day: "numeric", month: "short", timeZone: "UTC" });

/** Graduations « rondes » de 0 à `max` (4 intervalles au plus). */
function ticks(max: number): number[] {
  const top = Math.max(1, max);
  const rough = top / 4;
  const mag = 10 ** Math.floor(Math.log10(rough));
  const step = [1, 2, 5, 10].map((m) => m * mag).find((s) => s >= rough) ?? mag * 10;
  const out: number[] = [];
  for (let v = 0; v <= top + step - 1e-9; v += step) out.push(Math.round(v));
  return out;
}

function Frame({ children, yTicks, labels, hover }: { children: React.ReactNode; yTicks: { v: number; y: number }[]; labels: { x: number; text: string }[]; hover?: React.ReactNode }) {
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="h-auto w-full" role="img">
      {yTicks.map((t) => (
        <g key={t.v}>
          <line x1={M.left} x2={W - M.right} y1={t.y} y2={t.y} stroke="#e3e1dc" strokeWidth={1} />
          <text x={M.left - 6} y={t.y + 4} textAnchor="end" fontSize={11} fill="#6e7380">{t.v.toLocaleString("fr-FR")}</text>
        </g>
      ))}
      {labels.map((l) => <text key={l.text} x={l.x} y={H - 8} textAnchor="middle" fontSize={11} fill="#6e7380">{l.text}</text>)}
      {children}
      {hover}
    </svg>
  );
}

function Tooltip({ point, x, children }: { point: DayPoint; x: number; children: React.ReactNode }) {
  const left = x > W / 2;
  return (
    <div className="pointer-events-none absolute top-2 rounded-md border border-border bg-surface px-3 py-2 text-xs shadow-sm" style={left ? { left: "8px" } : { right: "8px" }}>
      <div className="mb-1 font-semibold text-text">{dayLabel(point.date)}</div>
      {children}
    </div>
  );
}

const Row = ({ color, label, value }: { color: string; label: string; value: number }) => (
  <div className="flex items-center gap-2 text-text-secondary">
    <span className="inline-block size-2.5 rounded-sm" style={{ background: color }} />
    <span>{label}</span>
    <span className="ml-auto pl-4 font-semibold text-text">{value.toLocaleString("fr-FR")}</span>
  </div>
);

const labelIndexes = (n: number): number[] => (n <= 1 ? [0] : [0, Math.floor((n - 1) / 3), Math.floor(((n - 1) * 2) / 3), n - 1].filter((v, i, a) => a.indexOf(v) === i));

/** Colonnes empilées par jour : App Store (bas) et Google Play (haut), séparées par un filet de la couleur du fond. */
export function DailyColumns({ data }: { data: DayPoint[] }) {
  const [hover, setHover] = useState<number | null>(null);
  const max = Math.max(1, ...data.map((p) => p.total));
  const t = ticks(max);
  const top = t[t.length - 1];
  const y = (v: number) => M.top + innerH - (v / top) * innerH;
  const slot = innerW / Math.max(1, data.length);
  const bar = Math.min(28, Math.max(2, slot * 0.7));
  const x = (i: number) => M.left + slot * i + (slot - bar) / 2;
  const point = hover != null ? data[hover] : null;
  return (
    <div className="relative">
      <Frame
        yTicks={t.map((v) => ({ v, y: y(v) }))}
        labels={labelIndexes(data.length).map((i) => ({ x: x(i) + bar / 2, text: dayLabel(data[i].date) }))}
        hover={data.map((p, i) => <rect key={p.date} x={M.left + slot * i} y={M.top} width={slot} height={innerH} fill="transparent" onMouseEnter={() => setHover(i)} onMouseLeave={() => setHover(null)} />)}
      >
        {data.map((p, i) => (
          <g key={p.date} opacity={hover == null || hover === i ? 1 : 0.55}>
            {p.ios > 0 && <rect x={x(i)} y={y(p.ios)} width={bar} height={y(0) - y(p.ios)} fill={STORE_COLORS.ios} rx={p.android > 0 ? 0 : 3} />}
            {p.android > 0 && <rect x={x(i)} y={y(p.total)} width={bar} height={Math.max(1, y(p.ios) - y(p.total) - (p.ios > 0 ? 2 : 0))} fill={STORE_COLORS.android} rx={3} />}
          </g>
        ))}
      </Frame>
      {point && hover != null && (
        <Tooltip point={point} x={x(hover)}>
          <Row color={STORE_COLORS.ios} label={STORE_LABELS.ios} value={point.ios} />
          <Row color={STORE_COLORS.android} label={STORE_LABELS.android} value={point.android} />
          <div className="mt-1 border-t border-border pt-1 text-text-secondary">Total <span className="float-right font-semibold text-text">{point.total.toLocaleString("fr-FR")}</span></div>
        </Tooltip>
      )}
    </div>
  );
}

/** Cumul des téléchargements : une ligne par boutique, repère au survol. Lignes de 2 px, marqueur de 8 px au survol seulement. */
export function CumulativeLines({ data }: { data: DayPoint[] }) {
  const [hover, setHover] = useState<number | null>(null);
  const max = Math.max(1, ...data.map((p) => p.cumulative));
  const t = ticks(max);
  const top = t[t.length - 1];
  const y = (v: number) => M.top + innerH - (v / top) * innerH;
  const x = (i: number) => M.left + (data.length <= 1 ? innerW / 2 : (innerW * i) / (data.length - 1));
  const path = (pick: (p: DayPoint) => number) => data.map((p, i) => `${i === 0 ? "M" : "L"}${x(i).toFixed(1)},${y(pick(p)).toFixed(1)}`).join(" ");
  const point = hover != null ? data[hover] : null;
  const lines: { key: "ios" | "android"; pick: (p: DayPoint) => number }[] = [
    { key: "ios", pick: (p) => p.cumulativeIos },
    { key: "android", pick: (p) => p.cumulativeAndroid },
  ];
  const step = data.length <= 1 ? innerW : innerW / (data.length - 1);
  return (
    <div className="relative">
      <Frame
        yTicks={t.map((v) => ({ v, y: y(v) }))}
        labels={labelIndexes(data.length).map((i) => ({ x: x(i), text: dayLabel(data[i].date) }))}
        hover={
          <>
            {hover != null && <line x1={x(hover)} x2={x(hover)} y1={M.top} y2={M.top + innerH} stroke="#6e7380" strokeWidth={1} strokeDasharray="3 3" />}
            {hover != null && lines.map((l) => <circle key={l.key} cx={x(hover)} cy={y(l.pick(data[hover]))} r={4} fill={STORE_COLORS[l.key]} stroke="#ffffff" strokeWidth={2} />)}
            {data.map((p, i) => <rect key={p.date} x={x(i) - step / 2} y={M.top} width={step} height={innerH} fill="transparent" onMouseEnter={() => setHover(i)} onMouseLeave={() => setHover(null)} />)}
          </>
        }
      >
        {lines.map((l) => <path key={l.key} d={path(l.pick)} fill="none" stroke={STORE_COLORS[l.key]} strokeWidth={2} strokeLinejoin="round" strokeLinecap="round" />)}
      </Frame>
      {point && hover != null && (
        <Tooltip point={point} x={x(hover)}>
          <Row color={STORE_COLORS.ios} label={STORE_LABELS.ios} value={point.cumulativeIos} />
          <Row color={STORE_COLORS.android} label={STORE_LABELS.android} value={point.cumulativeAndroid} />
          <div className="mt-1 border-t border-border pt-1 text-text-secondary">Cumul <span className="float-right font-semibold text-text">{point.cumulative.toLocaleString("fr-FR")}</span></div>
        </Tooltip>
      )}
    </div>
  );
}

/** Légende : toujours présente pour deux séries. */
export function StoreLegend() {
  return (
    <div className="flex gap-4 text-xs text-text-secondary">
      {(["ios", "android"] as const).map((k) => (
        <span key={k} className="inline-flex items-center gap-1.5">
          <span className="inline-block size-2.5 rounded-sm" style={{ background: STORE_COLORS[k] }} />
          {STORE_LABELS[k]}
        </span>
      ))}
    </div>
  );
}

/** Barre segmentée d'une application : App Store | Google Play, avec les chiffres écrits à côté (jamais la couleur seule). */
export function AppSplitBar({ name, ios, android, max }: { name: string; ios: number; android: number; max: number }) {
  const total = ios + android;
  const width = max > 0 ? (total / max) * 100 : 0;
  return (
    <div className="flex flex-col gap-1.5">
      <div className="flex items-baseline justify-between text-sm">
        <span className="font-medium text-text">{name}</span>
        <span className="font-display text-lg font-bold text-text">{total.toLocaleString("fr-FR")}</span>
      </div>
      <div className="h-3 w-full rounded-full bg-surface-muted">
        <div className="flex h-3 gap-0.5 overflow-hidden rounded-full" style={{ width: `${Math.max(width, total > 0 ? 2 : 0)}%` }}>
          {ios > 0 && <div style={{ flexGrow: ios, background: STORE_COLORS.ios }} />}
          {android > 0 && <div style={{ flexGrow: android, background: STORE_COLORS.android }} />}
        </div>
      </div>
      <span className="text-xs text-text-secondary">App Store {ios.toLocaleString("fr-FR")} · Google Play {android.toLocaleString("fr-FR")}</span>
    </div>
  );
}

/**
 * Mini-tendance pour une carte de tableau de bord : aire remplie + dernier point marqué, sans axes ni grille — le détail
 * (jour par jour, boutique par boutique) vit sur la page Téléchargements ; ici on ne montre que la direction.
 */
export function Sparkline({ values, color = "#476525", width = 112, height = 32 }: { values: number[]; color?: string; width?: number; height?: number }) {
  if (values.length < 2) return null;
  const max = Math.max(...values, 1);
  const stepX = width / (values.length - 1);
  const y = (v: number) => height - (v / max) * (height - 4) - 2;
  const points = values.map((v, i) => [i * stepX, y(v)] as const);
  const line = points.map(([x, py], i) => `${i === 0 ? "M" : "L"}${x.toFixed(1)},${py.toFixed(1)}`).join(" ");
  const area = `${line} L${width},${height} L0,${height} Z`;
  const [lastX, lastY] = points[points.length - 1];
  return (
    <svg viewBox={`0 0 ${width} ${height}`} width={width} height={height} className="shrink-0" role="img" aria-label="Tendance sur 14 jours">
      <path d={area} fill={color} fillOpacity={0.12} />
      <path d={line} fill="none" stroke={color} strokeWidth={1.75} strokeLinecap="round" strokeLinejoin="round" />
      <circle cx={lastX} cy={lastY} r={2.5} fill={color} />
    </svg>
  );
}
