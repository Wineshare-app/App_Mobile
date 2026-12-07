import type { ReactNode } from "react";
import { AlertTriangle, CheckCircle2, Info, Loader2, XCircle } from "lucide-react";
import { cn } from "@/lib/cn";

type AlertTone = "info" | "success" | "warning" | "error";

const ALERT_STYLES: Record<AlertTone, { box: string; icon: typeof Info }> = {
  info: { box: "bg-info-light text-info", icon: Info },
  success: { box: "bg-badge-green/15 text-badge-green", icon: CheckCircle2 },
  warning: { box: "bg-vip-light text-vip", icon: AlertTriangle },
  error: { box: "bg-danger-light text-danger", icon: XCircle },
};

export function Alert({ tone = "info", children }: { tone?: AlertTone; children: ReactNode }) {
  const { box, icon: Icon } = ALERT_STYLES[tone];
  return (
    <div className={cn("flex items-start gap-2 rounded-field px-4 py-3 text-sm", box)}>
      <Icon className="mt-0.5 size-4 shrink-0" />
      <div className="min-w-0 flex-1">{children}</div>
    </div>
  );
}

export function Spinner({ className }: { className?: string }) {
  return <Loader2 className={cn("size-5 animate-spin text-text-secondary", className)} />;
}

export function EmptyState({ title, description }: { title: string; description?: string }) {
  return (
    <div className="flex flex-col items-center justify-center gap-1 rounded-card border border-dashed border-border py-14 text-center">
      <p className="font-medium text-text">{title}</p>
      {description && <p className="text-sm text-text-secondary">{description}</p>}
    </div>
  );
}
