/**
 * Scheduled job registry. The same task functions can be driven by the cron
 * HTTP endpoint (cron-job.org, JOB_RUNNER=inline) today, or by the BullMQ
 * worker later, without changing the tasks themselves.
 *
 * Deliberately NOT scheduled: processDueAutopayContributions. Without a UPI
 * AutoPay mandate (Phase 2) it only creates Razorpay orders nobody can pay.
 */
import { processContributionDueStatuses } from "../../jobs/processors/autopay.processor";
import { processExpiredPendingOrders } from "../../jobs/processors/pending_order_expiry.processor";
import { notificationsService } from "../notifications/notifications.service";
import { installmentsService } from "../installments/installments.service";

export type ScheduledTask = {
  name: string;
  run: (now: Date) => Promise<unknown>;
};

export const SCHEDULED_JOBS = {
  /** Once a day, 09:00 IST. */
  daily: [
    {
      name: "contribution_due_statuses",
      run: () => processContributionDueStatuses(),
    },
    {
      name: "installment_reminders",
      run: (now) => installmentsService.runReminders(now),
    },
  ],
  /** Every 15 minutes. */
  frequent: [
    {
      name: "scheduled_notifications",
      run: () => notificationsService.processDueScheduledNotifications(100),
    },
    {
      name: "retry_unsent_notifications",
      run: () =>
        notificationsService.retryUnsentNotifications({
          olderThanMinutes: 5,
          maxAgeHours: 24,
          limit: 100,
        }),
    },
    {
      name: "pending_order_expiry",
      run: () => processExpiredPendingOrders(),
    },
  ],
} satisfies Record<string, ScheduledTask[]>;

export type ScheduledJobName = keyof typeof SCHEDULED_JOBS;

export function isScheduledJobName(value: string): value is ScheduledJobName {
  return Object.prototype.hasOwnProperty.call(SCHEDULED_JOBS, value);
}

export interface JobRunReport {
  job: ScheduledJobName;
  status: "ok" | "partial" | "failed" | "skipped_locked";
  started_at: string;
  duration_ms: number;
  tasks: Array<{ name: string; ok: boolean; result?: unknown; error?: string; duration_ms: number }>;
}

/** Runs every task of a job; one task failing does not stop the others. */
export async function runScheduledJob(
  job: ScheduledJobName,
  now: Date = new Date(),
): Promise<JobRunReport> {
  const started = Date.now();
  const tasks: JobRunReport["tasks"] = [];

  for (const task of SCHEDULED_JOBS[job] as ScheduledTask[]) {
    const taskStart = Date.now();
    try {
      const result = await task.run(now);
      tasks.push({ name: task.name, ok: true, result, duration_ms: Date.now() - taskStart });
    } catch (error) {
      tasks.push({
        name: task.name,
        ok: false,
        error: error instanceof Error ? error.message.slice(0, 500) : String(error),
        duration_ms: Date.now() - taskStart,
      });
    }
  }

  const failures = tasks.filter((task) => !task.ok).length;
  return {
    job,
    status: failures === 0 ? "ok" : failures === tasks.length ? "failed" : "partial",
    started_at: new Date(started).toISOString(),
    duration_ms: Date.now() - started,
    tasks,
  };
}
