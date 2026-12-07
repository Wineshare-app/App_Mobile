"use client";

import { LogOut } from "lucide-react";
import { useAuth } from "@/lib/auth/AuthProvider";

export function Topbar() {
  const { user, signOut } = useAuth();
  return (
    <header className="flex h-16 shrink-0 items-center justify-between border-b border-border bg-surface px-6">
      <span className="text-sm text-text-secondary">{user?.email}</span>
      <button type="button" onClick={() => signOut()} className="flex items-center gap-2 text-sm font-medium text-text-secondary hover:text-danger">
        <LogOut className="size-4" />
        Se déconnecter
      </button>
    </header>
  );
}
