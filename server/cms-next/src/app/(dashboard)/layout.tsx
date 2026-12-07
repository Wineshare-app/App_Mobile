"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { useAuth } from "@/lib/auth/AuthProvider";
import { isFirebaseConfigMissing } from "@/lib/firebase/client";
import { MissingFirebaseConfig } from "@/components/MissingFirebaseConfig";
import { Sidebar } from "@/components/layout/Sidebar";
import { Topbar } from "@/components/layout/Topbar";
import { Spinner } from "@/components/ui/Feedback";
import { Button } from "@/components/ui/Button";

/** Seuls les comptes portant le claim `admin: true` entrent ; la vraie barrière reste les règles Firestore et Storage. */
export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const { user, isAdmin, signOut } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (user === null) router.replace("/login");
  }, [user, router]);

  if (isFirebaseConfigMissing()) return <MissingFirebaseConfig />;

  if (user === undefined || user === null) {
    return (
      <div className="flex min-h-screen items-center justify-center">
        <Spinner className="size-8" />
      </div>
    );
  }

  if (!isAdmin) {
    return (
      <div className="flex min-h-screen flex-col items-center justify-center gap-4 p-8 text-center">
        <h1 className="font-display text-xl font-bold text-text">Accès réservé aux administrateurs de WineShare</h1>
        <p className="max-w-sm text-sm text-text-secondary">
          Le compte {user.email} n&apos;a pas les droits d&apos;administration. Demandez à un administrateur de vous les donner, puis reconnectez-vous.
        </p>
        <Button variant="secondary" onClick={() => signOut()}>Se déconnecter</Button>
      </div>
    );
  }

  return (
    <div className="flex h-screen">
      <Sidebar />
      <div className="flex min-w-0 flex-1 flex-col">
        <Topbar />
        <main className="flex-1 overflow-y-auto bg-background p-8">{children}</main>
      </div>
    </div>
  );
}
