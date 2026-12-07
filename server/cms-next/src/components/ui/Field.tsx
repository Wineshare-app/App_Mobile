import type { InputHTMLAttributes, ReactNode, SelectHTMLAttributes, TextareaHTMLAttributes } from "react";
import { cn } from "@/lib/cn";

const FIELD_BASE = "w-full rounded-field border px-4 py-2.5 text-sm text-text outline-none transition-colors placeholder:text-text-muted disabled:bg-surface-muted disabled:text-text-muted";
const FIELD_STATE = (error?: boolean) => (error ? "border-danger focus:border-danger" : "border-border focus:border-primary");

/** Libellé + astérisque rouge si requis (`WsFieldLabel`), description sous le libellé, erreur sous le champ si fournie. */
export function Field({ label, required, description, error, htmlFor, children }: { label: string; required?: boolean; description?: string; error?: string | null; htmlFor?: string; children: ReactNode }) {
  return (
    <div className="flex flex-col gap-1.5">
      <label htmlFor={htmlFor} className="text-sm font-medium text-text">
        {label}
        {required && <span className="text-danger"> *</span>}
      </label>
      {description && <p className="-mt-1 text-xs text-text-secondary">{description}</p>}
      {children}
      {error && <p className="text-xs text-danger">{error}</p>}
    </div>
  );
}

export function Input({ className, error, ...props }: InputHTMLAttributes<HTMLInputElement> & { error?: boolean }) {
  return <input className={cn(FIELD_BASE, FIELD_STATE(error), className)} {...props} />;
}

export function Textarea({ className, error, ...props }: TextareaHTMLAttributes<HTMLTextAreaElement> & { error?: boolean }) {
  return <textarea className={cn(FIELD_BASE, FIELD_STATE(error), "min-h-28 resize-y", className)} {...props} />;
}

export function Select({ className, error, children, ...props }: SelectHTMLAttributes<HTMLSelectElement> & { error?: boolean }) {
  return (
    <select className={cn(FIELD_BASE, FIELD_STATE(error), "bg-surface", className)} {...props}>
      {children}
    </select>
  );
}

export function Checkbox({ label, description, className, ...props }: InputHTMLAttributes<HTMLInputElement> & { label: string; description?: string }) {
  return (
    <label className={cn("flex items-start gap-3 text-sm", className)}>
      <input type="checkbox" className="mt-0.5 size-4 rounded border-border text-primary focus:ring-primary" {...props} />
      <span className="flex flex-col">
        <span className="font-medium text-text">{label}</span>
        {description && <span className="text-text-secondary">{description}</span>}
      </span>
    </label>
  );
}
