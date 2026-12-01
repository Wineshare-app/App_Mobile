/**
 * Évènements pro — logique pure des notifications d'inscrits (spec cycle de vie §2.3), sans Firebase,
 * testée par `event_notifications.test.ts`.
 */

export interface EventDates {
  startAt?: Date | null;
  endAt?: Date | null;
}

const ms = (d?: Date | null): number | null => (d == null ? null : d.getTime());

/** Le début ou la fin a changé (deux absents = égaux). Titre, places, `registeredCount`… sont ignorés. */
export function dateChanged(before: EventDates, after: EventDates): boolean {
  return ms(before.startAt) !== ms(after.startAt) || ms(before.endAt) !== ms(after.endAt);
}

/** Vrai si l'évènement n'a pas encore commencé. Un évènement sans date n'est jamais « à venir ». */
export function startsInFuture(startAt: Date | null | undefined, now: Date): boolean {
  return startAt != null && startAt.getTime() > now.getTime();
}

/** Timestamp Firestore (tout objet à `toDate()`) ou Date → Date ; le reste → null. */
export function asDate(v: unknown): Date | null {
  if (v instanceof Date) return v;
  if (v != null && typeof (v as { toDate?: unknown }).toDate === "function") return (v as { toDate: () => Date }).toDate();
  return null;
}

// Les fonctions tournent en UTC : l'heure annoncée aux inscrits est celle de Paris.
const PARIS = new Intl.DateTimeFormat("fr-FR", {
  timeZone: "Europe/Paris",
  weekday: "short",
  day: "numeric",
  month: "long",
  hour: "2-digit",
  minute: "2-digit",
  hourCycle: "h23",
});

interface Parts {
  day: string;
  time: string;
}

function parts(date: Date): Parts {
  const p = PARIS.formatToParts(date);
  const get = (type: string): string => p.find((x) => x.type === type)?.value ?? "";
  const hour = String(Number(get("hour")));
  const minute = get("minute");
  return {
    day: `${get("weekday")} ${get("day")} ${get("month")}`,
    time: minute === "00" ? `${hour}h` : `${hour}h${minute}`,
  };
}

/** « sam. 13 juin, 19h – 22h » ; fin un autre jour : « sam. 13 juin, 19h – dim. 14 juin, 2h ». */
export function formatEventRange(start: Date, end?: Date | null): string {
  const s = parts(start);
  const head = `${s.day}, ${s.time}`;
  if (end == null) return head;
  const e = parts(end);
  return e.day === s.day ? `${head} – ${e.time}` : `${head} – ${e.day}, ${e.time}`;
}

export function cancelledBody(title: string, vipCost: number): string {
  const refund =
    vipCost > 1 ? ` Vos ${vipCost} points VIP vous ont été recrédités.`
    : vipCost === 1 ? " Votre point VIP vous a été recrédité."
    : "";
  return `« ${title} » est annulé.${refund}`;
}

export function updatedBody(title: string, range: string): string {
  return `« ${title} » : nouvelle date, ${range}.`;
}
