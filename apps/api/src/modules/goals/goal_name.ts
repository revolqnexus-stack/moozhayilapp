import { SCHEME_DISPLAY_NAMES } from "../../config/schemes.constants";

const MONTHS = [
  "Jan", "Feb", "Mar", "Apr", "May", "Jun",
  "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];

/** Matches admin-panel defaults like "Crest — Customer" / "Aura Plan — Customer". */
const PLACEHOLDER_SUFFIX = /\s[—–-]\s*customer\s*$/i;

/**
 * A plan name worth showing: 3+ letters, contains a vowel, not one repeated
 * letter, not a 3-letter mash like "uvu", not an admin placeholder.
 */
export function isMeaningfulPlanName(raw: string | null | undefined): boolean {
  if (!raw) return false;
  const name = raw.trim();
  if (PLACEHOLDER_SUFFIX.test(name)) return false;
  const letters = name.toLowerCase().replace(/[^a-z]/g, "");
  if (letters.length < 3) return false;
  if (!/[aeiouy]/.test(letters)) return false;
  if (/^(.)\1+$/.test(letters)) return false;
  if (letters.length === 3 && letters[0] === letters[2]) return false;
  return true;
}

/** "Aura Plan · Dec 2026" from the scheme and the plan's start month. */
export function autoPlanName(schemeType: string, startDate: Date): string {
  const scheme = SCHEME_DISPLAY_NAMES[schemeType as keyof typeof SCHEME_DISPLAY_NAMES] ?? "Gold Plan";
  return `${scheme} · ${MONTHS[startDate.getUTCMonth()]} ${startDate.getUTCFullYear()}`;
}

/** Name to store / display: the customer's name if meaningful, else auto. */
export function resolvePlanName(
  raw: string | null | undefined,
  schemeType: string,
  startDate: Date,
): string {
  return isMeaningfulPlanName(raw)
    ? raw!.trim().replace(/\s+/g, " ")
    : autoPlanName(schemeType, startDate);
}
