/**
 * Pure reminder selection: given a goal's next due date and today's IST date,
 * which reminder (if any) belongs to today. Each reminder kind covers a window
 * of days so a missed cron run still catches up the next day, and the
 * idempotency key (goal + due date + kind) guarantees at most one send.
 */
import { dateOnlyDiffDays, formatDateOnlyIso } from "../../utils/ist";

export type ReminderKind =
  | "due_soon"
  | "due_today"
  | "overdue_2d"
  | "overdue_7d"
  | "nidhi_month_start"
  | "nidhi_month_end";

interface Window {
  kind: ReminderKind;
  /** Inclusive range of (today - dueDate) in days. */
  from: number;
  to: number;
}

// Negative = before the due date.
const FIXED_WINDOWS: Window[] = [
  { kind: "due_soon", from: -3, to: -1 },
  { kind: "due_today", from: 0, to: 1 },
  { kind: "overdue_2d", from: 2, to: 6 },
  { kind: "overdue_7d", from: 7, to: 13 },
];

export function selectFixedReminder(input: {
  dueDate: Date;
  today: Date;
}): ReminderKind | null {
  const offset = dateOnlyDiffDays(input.dueDate, input.today);
  const window = FIXED_WINDOWS.find((w) => offset >= w.from && offset <= w.to);
  return window?.kind ?? null;
}

/**
 * Gold Nidhi (flexible): nudge early in the month and near month end when
 * nothing has been deposited in the current IST month. Never in the plan's
 * first month.
 */
export function selectNidhiReminder(input: {
  startDate: Date;
  today: Date;
  depositedThisMonth: boolean;
}): ReminderKind | null {
  if (input.depositedThisMonth) return null;
  const sameStartMonth =
    input.startDate.getUTCFullYear() === input.today.getUTCFullYear() &&
    input.startDate.getUTCMonth() === input.today.getUTCMonth();
  if (sameStartMonth) return null;
  const day = input.today.getUTCDate();
  if (day >= 1 && day <= 5) return "nidhi_month_start";
  if (day >= 25) return "nidhi_month_end";
  return null;
}

export function reminderIdempotencyKey(input: {
  goalId: string;
  kind: ReminderKind;
  dueDate: Date;
}): string {
  const anchor =
    input.kind === "nidhi_month_start" || input.kind === "nidhi_month_end"
      ? formatDateOnlyIso(input.dueDate).slice(0, 7)
      : formatDateOnlyIso(input.dueDate);
  return `installment_reminder:${input.goalId}:${anchor}:${input.kind}`;
}

export function reminderTemplateKey(kind: ReminderKind): string {
  switch (kind) {
    case "due_soon":
      return "installment_due_soon";
    case "due_today":
      return "installment_due_today";
    case "overdue_2d":
    case "overdue_7d":
      return "installment_overdue";
    case "nidhi_month_start":
    case "nidhi_month_end":
      return "nidhi_monthly_nudge";
  }
}
