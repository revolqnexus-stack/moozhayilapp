/**
 * Builds a customer's installment ledger from database rows only: the goal's
 * schedule fields (start date, next due date, amount, duration, status) and
 * its contribution + payment transaction rows. Nothing here is hardcoded per
 * customer, and nothing trusts the client.
 *
 * A contribution counts as paid only when its status is `completed`, which the
 * server sets after verifying the payment (Razorpay signature / webhook, or an
 * admin-recorded showroom payment). Each completion advances the goal's
 * next due date by one month, so for fixed-amount schemes the n-th completed
 * contribution pays installment n.
 */
import { addMonths } from "../../utils/dates";
import { dateOnlyDiffDays, formatDateOnlyIso, istDayOf } from "../../utils/ist";

export type InstallmentStatus =
  | "paid"
  | "partially_paid"
  | "processing"
  | "due"
  | "overdue"
  | "upcoming"
  | "missed"
  | "cancelled";

export type PaymentChannel = "app" | "showroom";

export interface LedgerGoalInput {
  id: string;
  schemeType: string;
  status: string;
  monthlyAmountPaise: number;
  durationMonths: number;
  startDate: Date;
  nextContributionDate: Date;
}

export interface LedgerContributionInput {
  id: string;
  amountPaise: number;
  gramsCredited: string | null;
  goldRatePerGramPaise: number;
  status: string;
  type: string;
  contributionMonth: Date;
  completedAt: Date | null;
  failedAt: Date | null;
  failureReason: string | null;
  createdAt: Date;
  paymentTransaction: {
    id: string;
    status: string;
    provider: string;
    providerOrderId: string | null;
    providerPaymentId: string | null;
  } | null;
}

export interface LedgerReceipt {
  receipt_number: string;
  contribution_id: string;
  amount_paise: number;
  grams_credited: string | null;
  gold_rate_per_gram_paise: number;
  paid_at: string;
  channel: PaymentChannel;
  transaction_id: string | null;
  provider_payment_id: string | null;
  provider_order_id: string | null;
}

export interface LedgerInstallment {
  number: number;
  due_date: string;
  status: InstallmentStatus;
  amount_due_paise: number;
  amount_paid_paise: number;
  days_overdue: number;
  receipts: LedgerReceipt[];
  last_failure: { at: string; reason: string | null } | null;
}

export interface InstallmentLedger {
  goal_id: string;
  scheme_type: string;
  open_ended: boolean;
  summary: {
    total_installments: number | null;
    paid_count: number;
    remaining_count: number | null;
    paid_amount_paise: number;
    grams_paid: string;
    next_due_date: string | null;
    overdue_count: number;
    has_payment_processing: boolean;
    plan_status: string;
  };
  installments: LedgerInstallment[];
  receipts: LedgerReceipt[];
}

/** Days before the due date that an installment shows as "due". */
export const DUE_SOON_DAYS = 3;

const TERMINAL_STATUSES = new Set(["completed", "cancelled", "discontinued"]);
const IN_FLIGHT_TX_STATUSES = new Set(["pending", "authorized"]);

export function receiptNumberFor(contributionId: string, paidAt: Date): string {
  const day = formatDateOnlyIso(istDayOf(paidAt)).replace(/-/g, "");
  return `MZ-${day}-${contributionId.slice(0, 8).toUpperCase()}`;
}

function channelOf(contribution: LedgerContributionInput): PaymentChannel {
  const paymentId = contribution.paymentTransaction?.providerPaymentId ?? "";
  return paymentId.startsWith("admin_showroom:") ? "showroom" : "app";
}

function toReceipt(contribution: LedgerContributionInput): LedgerReceipt {
  const paidAt = contribution.completedAt ?? contribution.createdAt;
  const channel = channelOf(contribution);
  return {
    receipt_number: receiptNumberFor(contribution.id, paidAt),
    contribution_id: contribution.id,
    amount_paise: contribution.amountPaise,
    grams_credited: contribution.gramsCredited,
    gold_rate_per_gram_paise: contribution.goldRatePerGramPaise,
    paid_at: paidAt.toISOString(),
    channel,
    transaction_id: contribution.paymentTransaction?.id ?? null,
    provider_payment_id:
      channel === "app" ? contribution.paymentTransaction?.providerPaymentId ?? null : null,
    provider_order_id: contribution.paymentTransaction?.providerOrderId ?? null,
  };
}

function sumGrams(receipts: LedgerReceipt[]): string {
  // Sum in 1/10000 g integer units to avoid float drift.
  const units = receipts.reduce((total, receipt) => {
    if (!receipt.grams_credited) return total;
    return total + Math.round(Number(receipt.grams_credited) * 10_000);
  }, 0);
  return (units / 10_000).toFixed(4);
}

function totalInstallmentsFor(goal: LedgerGoalInput): number | null {
  if (goal.schemeType === "gold_nidhi") return null;
  if (goal.schemeType === "crest") return 1;
  return Math.max(1, goal.durationMonths);
}

function unpaidStatus(input: {
  goalTerminal: boolean;
  dueDate: Date;
  today: Date;
}): { status: InstallmentStatus; daysOverdue: number } {
  const daysUntilDue = dateOnlyDiffDays(input.today, input.dueDate);
  if (input.goalTerminal) {
    return {
      status: daysUntilDue < 0 ? "missed" : "cancelled",
      daysOverdue: 0,
    };
  }
  if (daysUntilDue < 0) {
    return { status: "overdue", daysOverdue: -daysUntilDue };
  }
  if (daysUntilDue <= DUE_SOON_DAYS) {
    return { status: "due", daysOverdue: 0 };
  }
  return { status: "upcoming", daysOverdue: 0 };
}

function latestFailure(contributions: LedgerContributionInput[]) {
  const failed = contributions
    .filter((row) => row.status === "payment_failed" && row.failedAt)
    .sort((a, b) => (b.failedAt?.getTime() ?? 0) - (a.failedAt?.getTime() ?? 0))[0];
  return failed?.failedAt
    ? { at: failed.failedAt.toISOString(), reason: failed.failureReason }
    : null;
}

function hasInFlightPayment(contributions: LedgerContributionInput[]): boolean {
  return contributions.some(
    (row) =>
      row.status === "processing" ||
      (row.status !== "completed" &&
        row.paymentTransaction !== null &&
        IN_FLIGHT_TX_STATUSES.has(row.paymentTransaction.status)),
  );
}

export function buildInstallmentLedger(input: {
  goal: LedgerGoalInput;
  contributions: LedgerContributionInput[];
  today: Date;
}): InstallmentLedger {
  const { goal, today } = input;
  const goalTerminal = TERMINAL_STATUSES.has(goal.status);
  const completed = input.contributions
    .filter((row) => row.status === "completed")
    .sort(
      (a, b) =>
        (a.completedAt ?? a.createdAt).getTime() -
        (b.completedAt ?? b.createdAt).getTime(),
    );
  const unpaid = input.contributions.filter((row) => row.status !== "completed");
  const receipts = completed.map(toReceipt);
  const inFlight = hasInFlightPayment(unpaid);
  const failure = latestFailure(unpaid);

  if (goal.schemeType === "gold_nidhi") {
    return buildOpenEndedLedger({ goal, today, receipts, inFlight, failure, goalTerminal });
  }

  const total = totalInstallmentsFor(goal) ?? 1;
  const installments: LedgerInstallment[] = [];
  let dueDate = goal.startDate;
  let nextUnpaidSeen = false;

  for (let index = 0; index < total; index += 1) {
    const number = index + 1;
    const receipt = receipts[index];

    if (receipt) {
      installments.push({
        number,
        due_date: formatDateOnlyIso(dueDate),
        status: "paid",
        amount_due_paise: goal.monthlyAmountPaise,
        amount_paid_paise: receipt.amount_paise,
        days_overdue: 0,
        receipts: [receipt],
        last_failure: null,
      });
    } else {
      // The server's next due date is authoritative for the first unpaid
      // installment; later ones follow monthly from it.
      if (!nextUnpaidSeen) {
        dueDate = goal.nextContributionDate;
      }
      const isNext = !nextUnpaidSeen;
      nextUnpaidSeen = true;
      const { status, daysOverdue } = unpaidStatus({ goalTerminal, dueDate, today });
      installments.push({
        number,
        due_date: formatDateOnlyIso(dueDate),
        status: isNext && inFlight && !goalTerminal ? "processing" : status,
        amount_due_paise: goal.monthlyAmountPaise,
        amount_paid_paise: 0,
        days_overdue: daysOverdue,
        receipts: [],
        last_failure: isNext ? failure : null,
      });
    }

    dueDate = addMonths(dueDate, 1);
  }

  // More completed payments than scheduled installments (should not happen
  // for locked schemes) are still shown so no money is hidden.
  const extra = receipts.slice(total);
  const paidCount = Math.min(receipts.length, total);
  const next = installments.find((row) => row.status !== "paid");

  return {
    goal_id: goal.id,
    scheme_type: goal.schemeType,
    open_ended: false,
    summary: {
      total_installments: total,
      paid_count: paidCount,
      remaining_count: Math.max(total - paidCount, 0),
      paid_amount_paise: receipts.reduce((sum, row) => sum + row.amount_paise, 0),
      grams_paid: sumGrams(receipts),
      next_due_date: !goalTerminal && next ? next.due_date : null,
      overdue_count: installments.filter((row) => row.status === "overdue").length,
      has_payment_processing: inFlight,
      plan_status: goal.status,
    },
    installments: extra.length
      ? [
          ...installments,
          ...extra.map((receipt, offset) => ({
            number: total + offset + 1,
            due_date: formatDateOnlyIso(istDayOf(new Date(receipt.paid_at))),
            status: "paid" as const,
            amount_due_paise: receipt.amount_paise,
            amount_paid_paise: receipt.amount_paise,
            days_overdue: 0,
            receipts: [receipt],
            last_failure: null,
          })),
        ]
      : installments,
    receipts: [...receipts].reverse(),
  };
}

/**
 * Gold Nidhi takes flexible deposits. Each IST calendar month from the start
 * month is one row; the monthly amount is the target. Deposits are matched to
 * the month they were paid in.
 */
function buildOpenEndedLedger(input: {
  goal: LedgerGoalInput;
  today: Date;
  receipts: LedgerReceipt[];
  inFlight: boolean;
  failure: { at: string; reason: string | null } | null;
  goalTerminal: boolean;
}): InstallmentLedger {
  const { goal, today, receipts } = input;
  const monthKey = (date: Date) => formatDateOnlyIso(date).slice(0, 7);
  const byMonth = new Map<string, LedgerReceipt[]>();
  for (const receipt of receipts) {
    const key = monthKey(istDayOf(new Date(receipt.paid_at)));
    byMonth.set(key, [...(byMonth.get(key) ?? []), receipt]);
  }

  const start = new Date(
    Date.UTC(goal.startDate.getUTCFullYear(), goal.startDate.getUTCMonth(), 1),
  );
  const currentMonth = new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), 1));
  const installments: LedgerInstallment[] = [];
  let cursor = start;
  let number = 1;

  // Rows up to the current month, plus next month as "upcoming" when active.
  const lastMonth = input.goalTerminal ? currentMonth : addMonths(currentMonth, 1);
  while (cursor.getTime() <= lastMonth.getTime() && number <= 600) {
    const key = monthKey(cursor);
    const monthReceipts = byMonth.get(key) ?? [];
    const paid = monthReceipts.reduce((sum, row) => sum + row.amount_paise, 0);
    const isPast = cursor.getTime() < currentMonth.getTime();
    const isCurrent = cursor.getTime() === currentMonth.getTime();

    let status: InstallmentStatus;
    if (paid >= goal.monthlyAmountPaise) status = "paid";
    else if (paid > 0) status = "partially_paid";
    else if (input.goalTerminal) status = isPast || isCurrent ? "missed" : "cancelled";
    else if (isCurrent && input.inFlight) status = "processing";
    else if (isPast) status = "missed";
    else if (isCurrent) status = "due";
    else status = "upcoming";

    installments.push({
      number,
      due_date: formatDateOnlyIso(cursor),
      status,
      amount_due_paise: goal.monthlyAmountPaise,
      amount_paid_paise: paid,
      days_overdue: 0,
      receipts: monthReceipts,
      last_failure: isCurrent ? input.failure : null,
    });

    cursor = addMonths(cursor, 1);
    number += 1;
  }

  const current = installments.find((row) => row.due_date.slice(0, 7) === monthKey(currentMonth));

  return {
    goal_id: goal.id,
    scheme_type: goal.schemeType,
    open_ended: true,
    summary: {
      total_installments: null,
      paid_count: installments.filter((row) => row.status === "paid").length,
      remaining_count: null,
      paid_amount_paise: receipts.reduce((sum, row) => sum + row.amount_paise, 0),
      grams_paid: sumGrams(receipts),
      next_due_date:
        !input.goalTerminal && current && current.status !== "paid"
          ? current.due_date
          : null,
      overdue_count: 0,
      has_payment_processing: input.inFlight,
      plan_status: goal.status,
    },
    installments: installments.reverse(),
    receipts: [...receipts].reverse(),
  };
}
