"use client";

import { useMemo, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import { doc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { useDocumentData } from "@/lib/firebase/hooks";
import { presenceLabel, type UserAccount } from "@/lib/users";
import { PageHeader } from "@/components/ui/PageHeader";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Spinner, Alert } from "@/components/ui/Feedback";
import { Button } from "@/components/ui/Button";
import { DeleteAccountDialog } from "@/components/users/DeleteAccountDialog";

function Field({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex flex-col">
      <span className="text-xs text-text-secondary">{label}</span>
      <span className="font-medium text-text">{value}</span>
    </div>
  );
}

export default function UserDetailPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const ref = useMemo(() => doc(db(), "users", id), [id]);
  const { data: user, error } = useDocumentData<UserAccount>(ref);

  if (error) return <Alert tone="error">Le compte n&apos;a pas pu être lu.</Alert>;
  if (user === undefined) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (user === null) return <Alert tone="error">Ce compte n&apos;existe plus.</Alert>;

  const name = [user.firstname, user.lastname].filter(Boolean).join(" ") || user.pseudo || "Compte";

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title={name} actions={<Button variant="destructive" onClick={() => setConfirmingDelete(true)}>Supprimer le compte</Button>} />
      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Identité</h2></CardHeader>
        <CardBody className="grid grid-cols-2 gap-4 sm:grid-cols-3">
          <Field label="E-mail" value={user.email ?? "—"} />
          <Field label="Prénom" value={user.firstname ?? "—"} />
          <Field label="Nom" value={user.lastname ?? "—"} />
          <Field label="Pseudo" value={user.pseudo ?? "—"} />
          <Field label="Type de compte" value={user.userType === "pro" ? "Professionnel" : "Utilisateur"} />
          <Field label="Inscrit le" value={user.createdAt?.toLocaleString("fr-FR") ?? "—"} />
          <Field label="Présence" value={presenceLabel(user)} />
        </CardBody>
      </Card>
      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Activité</h2></CardHeader>
        <CardBody className="grid grid-cols-2 gap-4 sm:grid-cols-4">
          <Field label="Ville" value={user.userData?.city ?? "—"} />
          <Field label="Points VIP" value={String(user.userData?.vipPoints ?? 0)} />
          <Field label="Publications" value={String(user.userData?.postCount ?? 0)} />
          <Field label="Vins dégustés" value={String(user.userData?.wineCount ?? 0)} />
          <Field label="Établissements visités" value={String(user.userData?.establishmentCount ?? 0)} />
          <Field label="Amis" value={String(user.userData?.friendCount ?? 0)} />
          <Field label="Abonnés" value={String(user.userData?.followerCount ?? 0)} />
          <Field label="Abonnements" value={String(user.userData?.followingCount ?? 0)} />
        </CardBody>
      </Card>
      <DeleteAccountDialog uids={[id]} open={confirmingDelete} onClose={() => setConfirmingDelete(false)} onDone={() => router.push("/users")} />
      <DeleteAccountDialog uids={[id]} open={confirmingDelete} onClose={() => setConfirmingDelete(false)} onDone={() => router.push("/users")} />
    </div>
  );
}
