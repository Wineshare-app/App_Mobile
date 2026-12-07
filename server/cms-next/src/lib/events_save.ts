import { doc, getDoc, serverTimestamp } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { checkEvent, eventFromEstablishment } from "@/lib/event_denorm";
import type { EventDraft } from "@/components/events/EventForm";

/**
 * Même logique que `onPreSave` de l'ancien CMS : revalide la cohérence de l'évènement, puis recopie nom/ville/adresse
 * de la fiche visée (recherchée par son identifiant). Lève une erreur (message à afficher) si quelque chose cloche.
 */
export async function prepareEventSave(draft: EventDraft): Promise<Record<string, unknown>> {
  const checked = checkEvent(draft);
  if (checked.error !== null) throw new Error(checked.error);
  const id = String(draft.establishmentId ?? "").trim();
  if (id === "" || id.includes("/")) throw new Error(`Fiche « ${id} » introuvable : vérifiez l'identifiant de l'établissement.`);
  const snap = await getDoc(doc(db(), "establishments", id));
  const place = eventFromEstablishment(snap.exists() ? snap.data() : null);
  if (place === null) throw new Error(`Fiche « ${id} » introuvable : vérifiez l'identifiant de l'établissement.`);
  const registeredCount = typeof draft.registeredCount === "number" ? draft.registeredCount : 0;
  return {
    title: draft.title, category: draft.category, description: draft.description ?? null, image: draft.image ?? null,
    establishmentId: id, ...place,
    startAt: draft.startAt, endAt: draft.endAt ?? null, capacity: draft.capacity,
    free: checked.free, vipCost: checked.vipCost, paidOnSite: checked.paidOnSite, onSitePrice: checked.onSitePrice, registrationUrl: checked.registrationUrl,
    partner: true, registeredCount, updatedAt: serverTimestamp(),
  };
}
