import type { HTMLAttributes } from "react";
import { cn } from "@/lib/cn";

export type BadgeTone = "neutral" | "success" | "warning" | "danger" | "info";

const TONES: Record<BadgeTone, string> = {
  neutral: "bg-surface-muted text-text-secondary",
  success: "bg-badge-green/15 text-badge-green",
  warning: "bg-vip-light text-vip",
  danger: "bg-danger-light text-danger",
  info: "bg-info-light text-info",
};

interface BadgeProps extends HTMLAttributes<HTMLSpanElement> {
  tone?: BadgeTone;
}

/** Pastille pilule (radius-chip), même langage que les chips de l'app. */
export function Badge({ tone = "neutral", className, ...props }: BadgeProps) {
  return <span className={cn("inline-flex items-center rounded-chip px-3 py-1 text-xs font-semibold", TONES[tone], className)} {...props} />;
}
