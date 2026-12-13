"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  CalendarDays, ClipboardCheck, Download, FileText, LayoutDashboard, PartyPopper, ShieldCheck, Store, Users, Wine,
} from "lucide-react";
import { cn } from "@/lib/cn";

interface NavItem { href: string; label: string; icon: typeof Store }
interface NavGroup { title: string; items: NavItem[] }

/** Mêmes regroupements que le menu de l'ancien CMS (`App.tsx` : `group` de chaque collection). */
const GROUPS: NavGroup[] = [
  {
    title: "Partenaires",
    items: [
      { href: "/establishments/partner", label: "Établissements partenaires", icon: Wine },
      { href: "/establishments/premium", label: "Établissements Premium", icon: Store },
      { href: "/establishments/all", label: "Tous les établissements", icon: Store },
      { href: "/events", label: "Évènements partenaires", icon: PartyPopper },
      { href: "/salons", label: "Salons", icon: CalendarDays },
    ],
  },
  {
    title: "Contenu",
    items: [{ href: "/articles", label: "Articles du blog", icon: FileText }],
  },
  {
    title: "Statistiques",
    items: [{ href: "/downloads", label: "Téléchargements", icon: Download }],
  },
  {
    title: "Utilisateurs",
    items: [
      { href: "/users", label: "Comptes", icon: Users },
      { href: "/kyb", label: "Dossiers KYB", icon: ShieldCheck },
      { href: "/waitlist", label: "Pré-inscriptions pros", icon: ClipboardCheck },
    ],
  },
];

export function Sidebar() {
  const pathname = usePathname();
  return (
    <nav className="flex h-full w-64 shrink-0 flex-col gap-6 overflow-y-auto border-r border-border bg-surface px-4 py-6">
      <Link href="/" className="px-2 font-display text-lg font-bold text-primary-dark">
        WineShare
      </Link>
      <Link
        href="/"
        className={cn(
          "flex items-center gap-2 rounded-field px-3 py-2 text-sm font-medium",
          pathname === "/" ? "bg-primary-light text-primary-dark" : "text-text-secondary hover:bg-surface-muted",
        )}
      >
        <LayoutDashboard className="size-4" />
        Tableau de bord
      </Link>
      {GROUPS.map((group) => (
        <div key={group.title} className="flex flex-col gap-1">
          <p className="px-3 text-xs font-semibold uppercase tracking-wide text-text-muted">{group.title}</p>
          {group.items.map((item) => {
            const active = pathname.startsWith(item.href);
            return (
              <Link
                key={item.href}
                href={item.href}
                className={cn(
                  "flex items-center gap-2 rounded-field px-3 py-2 text-sm font-medium",
                  active ? "bg-primary-light text-primary-dark" : "text-text-secondary hover:bg-surface-muted",
                )}
              >
                <item.icon className="size-4" />
                {item.label}
              </Link>
            );
          })}
        </div>
      ))}
    </nav>
  );
}
