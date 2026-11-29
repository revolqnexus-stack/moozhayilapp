import { notificationsService } from "../../modules/notifications/notifications.service";
import { installmentsService } from "../../modules/installments/installments.service";

/**
 * Installment reminders now live in installmentsService.runReminders
 * (IST dates, idempotent per goal + due date + kind). Kept as the worker's
 * entry point so the BullMQ worker and the cron endpoint behave the same.
 */
export async function processContributionReminders(): Promise<number> {
  const result = await installmentsService.runReminders();
  return result.sent;
}

export async function processScheduledNotifications(): Promise<number> {
  return notificationsService.processDueScheduledNotifications();
}
