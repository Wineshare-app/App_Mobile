/** Concatène des classes Tailwind, en ignorant les valeurs fausses (`false`, `undefined`, `""`). */
export function cn(...classes: Array<string | false | null | undefined>): string {
  return classes.filter(Boolean).join(" ");
}
