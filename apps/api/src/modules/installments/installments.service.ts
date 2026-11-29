import type { Prisma } from "@prisma/client";
import { prisma } from "../../db/prisma";
import { AppError } from "../../middleware/error.middleware";
import { formatPaise } from "../../utils/money";
import { decimalString } from "../../utils/gold";
import { formatDateOnlyLabel, formatDateOnlyIso, istDayOf, istToday } from "../../utils/ist";
import { notificationsService } from "../notifications/notifications.service";
import {
  buildInstallmentLedger,
  type InstallmentLedger,
  type LedgerContributionInput,
} from "./installment_ledger";
import {
  reminderIdempotencyKey,
  reminderTemplateKey,
  selectFixedReminder,
  selectNidhiReminder,
  type ReminderKind,
} from "./installment_reminders";

const contributionSelect = {
  id: true,
  amountPaise: true,
  gramsCredited: true,
  goldRatePerGramPaise: true,
  status: true,
  type: true,
  contributionMonth: true,
  completedAt: true,
  failedAt: true,
  failureReason: true,
  createdAt: true,
  paymentTransaction: {
    select: {
      id: true,
      status: true,
      provider: true,
      providerOrderId: true,
      providerPaymentId: true,
    },
  },
} satisfies Prisma.ContributionSelect;

type ContributionRow = Prisma.ContributionGetPayload<{ select: typeof contributionSelect }>;

function toLedgerContribution(row: ContributionRow): LedgerContributionInput {
  return {
    ...row,
    gramsCredited: row.gramsCredited ? decimalString(row.gramsCredited) : null,
    paymentTransaction: row.paymentTransaction
      ? { ...row.paymentTransaction, provider: String(row.paymentTransaction.provider) }
      : null,
  };
}

const ACTIVE_STATUSES = ["active", "contribution_due", "paused"] as const;

export interface ReminderRunResult {
  goals_checked: number;
  sent: number;
  already_sent: number;
  skipped_preference: number;
  skipped_processing: number;
  errors: number;
}

export class InstallmentsService {
  async ledgerForGoal(input: { goalId: string; userId?: string; now?: Date }): Promise<InstallmentLedger> {
    const goal = await prisma.goal.findFirst({
      where: {
        id: input.goalId,
        deletedAt: null,
        ...(input.userId ? { userId: input.userId } : {}),
      },
      select: {
        id: true,
        schemeType: true,
        status: true,
        monthlyAmountPaise: true,
        durationMonths: true,
        startDate: true,
        nextContributionDate: true,
      },
    });
    if (!goal) {
      throw new AppError(404, "NOT_FOUND", "Goal does not exist");
    }

    const contributions = await prisma.contribution.findMany({
      where: { goalId: goal.id },
      select: contributionSelect,
      orderBy: { createdAt: "asc" },
    });

    return buildInstallmentLedger({
      goal: { ...goal, schemeType: String(goal.schemeType), status: String(goal.status) },
      contributions: contributions.map(toLedgerContribution),
      today: istToday(input.now),
    });
  }

  /**
   * Send at most one installment reminder per goal per due date per kind.
   * Safe to run any number of times a day.
   */
  async runReminders(now: Date = new Date()): Promise<ReminderRunResult> {
    const today = istToday(now);
    const result: ReminderRunResult = {
      goals_checked: 0,
      sent: 0,
      already_sent: 0,
      skipped_preference: 0,
      skipped_processing: 0,
      errors: 0,
    };

    const goals = await prisma.goal.findMany({
      where: {
        deletedAt: null,
        status: { in: ["active", "contribution_due"] },
        user: { deletedAt: null },
      },
      select: {
        id: true,
        userId: true,
        name: true,
        schemeType: true,
        monthlyAmountPaise: true,
        startDate: true,
        nextContributionDate: true,
      },
    });

    for (const goal of goals) {
      result.goals_checked += 1;
      try {
        let kind: ReminderKind | null;
        let anchor: Date;

        if (goal.schemeType === "gold_nidhi") {
          const monthStart = new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), 1));
          const deposits = await prisma.contribution.findMany({
            where: { goalId: goal.id, status: "completed", completedAt: { not: null } },
            select: { completedAt: true },
            orderBy: { completedAt: "desc" },
            take: 5,
          });
          const depositedThisMonth = deposits.some((row) => {
            const day = istDayOf(row.completedAt as Date);
            return day.getTime() >= monthStart.getTime();
          });
          kind = selectNidhiReminder({ startDate: goal.startDate, today, depositedThisMonth });
          anchor = monthStart;
        } else {
          kind = selectFixedReminder({ dueDate: goal.nextContributionDate, today });
          anchor = goal.nextContributionDate;
        }

        if (!kind) continue;

        // Do not nag while a payment for this goal is being confirmed.
        const inFlight = await prisma.contribution.count({
          where: {
            goalId: goal.id,
            OR: [
              { status: "processing" },
              {
                status: { not: "completed" },
                paymentTransaction: { status: { in: ["pending", "authorized"] } },
              },
            ],
          },
        });
        if (inFlight > 0) {
          result.skipped_processing += 1;
          continue;
        }

        const extra =
          goal.schemeType === "aura" && kind === "overdue_7d"
            ? "Two missed installments in a row close an Aura plan."
            : kind === "overdue_2d" || kind === "overdue_7d"
              ? "Pay in the app to keep your plan on track."
              : "";

        const outcome = await notificationsService.enqueueOnce({
          userId: goal.userId,
          type: "contribution_due",
          templateKey: reminderTemplateKey(kind),
          variables: {
            goal_name: goal.name,
            amount_display: formatPaise(goal.monthlyAmountPaise),
            due_label: formatDateOnlyLabel(anchor),
            extra,
          },
          deepLink: `/goals/${goal.id}`,
          metadata: {
            source: "installment_reminder",
            goal_id: goal.id,
            kind,
            due_date: formatDateOnlyIso(anchor),
            ist_date: formatDateOnlyIso(today),
          },
          idempotencyKey: reminderIdempotencyKey({ goalId: goal.id, kind, dueDate: anchor }),
        });

        if (outcome.created) result.sent += 1;
        else if (outcome.skippedByPreference) result.skipped_preference += 1;
        else result.already_sent += 1;
      } catch (error) {
        result.errors += 1;
        console.error(
          JSON.stringify({
            level: "error",
            message: "Installment reminder failed",
            goalId: goal.id,
            error: error instanceof Error ? error.message : String(error),
          }),
        );
      }
    }

    return result;
  }

  /** Admin CRM: overdue accounts, failed payments, reminder history, cron runs. */
  async adminOverview(now: Date = new Date()) {
    const today = istToday(now);

    const overdueGoals = await prisma.goal.findMany({
      where: {
        deletedAt: null,
        status: { in: [...ACTIVE_STATUSES] },
        schemeType: { not: "gold_nidhi" },
        nextContributionDate: { lt: today },
      },
      select: {
        id: true,
        name: true,
        schemeType: true,
        status: true,
        monthlyAmountPaise: true,
        nextContributionDate: true,
        user: { select: { id: true, name: true, phone: true } },
      },
      orderBy: { nextContributionDate: "asc" },
      take: 200,
    });

    const failedPayments = await prisma.contribution.findMany({
      where: { status: "payment_failed" },
      select: {
        id: true,
        amountPaise: true,
        failedAt: true,
        failureReason: true,
        goal: { select: { id: true, name: true, schemeType: true } },
        user: { select: { id: true, name: true, phone: true } },
        paymentTransaction: { select: { providerOrderId: true, failureCode: true, failureMessage: true } },
      },
      orderBy: { failedAt: "desc" },
      take: 100,
    });

    const reminders = await prisma.notification.findMany({
      where: { idempotencyKey: { startsWith: "installment_reminder:" } },
      select: {
        id: true,
        title: true,
        body: true,
        isSent: true,
        sentAt: true,
        createdAt: true,
        metadata: true,
        user: { select: { id: true, name: true, phone: true } },
      },
      orderBy: { createdAt: "desc" },
      take: 100,
    });

    const cronRuns = await prisma.auditLog.findMany({
      where: { action: "cron_run" },
      select: { id: true, after: true, reason: true, createdAt: true },
      orderBy: { createdAt: "desc" },
      take: 30,
    });

    const orphanPayments = await prisma.auditLog.findMany({
      where: { action: "orphan_contribution_payment" },
      select: { id: true, after: true, createdAt: true },
      orderBy: { createdAt: "desc" },
      take: 50,
    });

    return {
      ist_today: formatDateOnlyIso(today),
      overdue: overdueGoals.map((goal) => {
        const days = Math.round((today.getTime() - goal.nextContributionDate.getTime()) / 86_400_000);
        return {
          goal_id: goal.id,
          goal_name: goal.name,
          scheme_type: goal.schemeType,
          status: goal.status,
          amount_paise: goal.monthlyAmountPaise,
          amount_display: formatPaise(goal.monthlyAmountPaise),
          due_date: formatDateOnlyIso(goal.nextContributionDate),
          days_overdue: days,
          customer: goal.user,
        };
      }),
      failed_payments: failedPayments.map((row) => ({
        contribution_id: row.id,
        amount_display: formatPaise(row.amountPaise),
        failed_at: row.failedAt?.toISOString() ?? null,
        reason:
          row.failureReason ??
          row.paymentTransaction?.failureMessage ??
          row.paymentTransaction?.failureCode ??
          null,
        provider_order_id: row.paymentTransaction?.providerOrderId ?? null,
        goal: row.goal,
        customer: row.user,
      })),
      reminders: reminders.map((row) => ({
        id: row.id,
        title: row.title,
        body: row.body,
        sent: row.isSent,
        sent_at: row.sentAt?.toISOString() ?? null,
        created_at: row.createdAt.toISOString(),
        kind: (row.metadata as Record<string, unknown> | null)?.kind ?? null,
        goal_id: (row.metadata as Record<string, unknown> | null)?.goal_id ?? null,
        customer: row.user,
      })),
      cron_runs: cronRuns.map((row) => ({
        id: row.id,
        at: row.createdAt.toISOString(),
        status: row.reason,
        result: row.after,
      })),
      orphan_payments: orphanPayments.map((row) => ({
        id: row.id,
        at: row.createdAt.toISOString(),
        detail: row.after,
      })),
    };
  }
}

export const installmentsService = new InstallmentsService();
