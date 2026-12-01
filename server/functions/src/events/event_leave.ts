import { startsInFuture } from "./event_notifications";

/** Raison du refus d'une désinscription, ou null si elle est permise : il faut être inscrit et l'évènement ne doit pas avoir commencé. */
export function leaveRefusal(p: { joined: boolean; startAt: Date | null; now: Date }): string | null {
  if (!p.joined) return "vous n'êtes pas inscrit à cet évènement";
  if (!startsInFuture(p.startAt, p.now)) return "l'évènement a déjà commencé";
  return null;
}
