/**
 * India Standard Time helpers. IST is UTC+05:30 with no daylight saving, so a
 * fixed offset is exact. Installment due dates are stored as date-only values
 * (UTC midnight of the calendar day); "today" for scheduling must be the IST
 * calendar day, not the server's UTC day.
 */
const IST_OFFSET_MS = (5 * 60 + 30) * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;

/** IST calendar day of `now`, as a date-only value (UTC midnight). */
export function istToday(now: Date = new Date()): Date {
  const shifted = new Date(now.getTime() + IST_OFFSET_MS);
  return new Date(
    Date.UTC(shifted.getUTCFullYear(), shifted.getUTCMonth(), shifted.getUTCDate()),
  );
}

/** Add whole days to a date-only value. */
export function addDateOnlyDays(dateOnly: Date, days: number): Date {
  return new Date(dateOnly.getTime() + days * DAY_MS);
}

/** Whole days from `from` to `to` (both date-only). Negative if `to` is earlier. */
export function dateOnlyDiffDays(from: Date, to: Date): number {
  return Math.round((to.getTime() - from.getTime()) / DAY_MS);
}

/** YYYY-MM-DD for a date-only value. */
export function formatDateOnlyIso(dateOnly: Date): string {
  return dateOnly.toISOString().slice(0, 10);
}

/** "12 Dec 2026" for a date-only value. */
export function formatDateOnlyLabel(dateOnly: Date): string {
  return dateOnly.toLocaleDateString("en-IN", {
    day: "numeric",
    month: "short",
    year: "numeric",
    timeZone: "UTC",
  });
}

/** IST calendar day (date-only) on which an instant occurred. */
export function istDayOf(instant: Date): Date {
  return istToday(instant);
}
