# Findings

## Schema
- Goal: monthlyAmountPaise, durationMonths, startDate(Date), nextContributionDate(Date), status (active|contribution_due|paused|completed|cancelled|discontinued), cancelledAt/discontinuedAt.
- Contribution: unique(goalId, contributionMonth, type[autopay|manual]); status scheduled|pending_payment|processing|completed|payment_failed|cancelled|refunded; gramsCredited, goldRatePerGramPaise, completedAt, failedAt, failureReason, paymentTransactionId.
- PaymentTransaction: providerPaymentId unique, providerOrderId, idempotencyKey unique, status created..captured..failed.
- Notification: idempotencyKey UNIQUE (good for reminder dedupe), type enum includes contribution_due/success/failed.
- NotificationPreference: pushEnabled, contributionsEnabled.
- WebhookEvent: unique(provider, providerEventId).

## Payment flow (do not change capture logic)
- Manual contribute: creates Contribution(manual, pending_payment) with contributionMonth = goal.nextContributionDate (Aura) or today (others) -> Razorpay order -> app checkout -> POST /payments/verify-razorpay (server HMAC signature check) -> applyPaymentCapture -> completeContribution.
- completeContribution: idempotent (status check + conditional updateMany in tx; gold ledger idempotency key contributionCreditLedgerKey). Advances nextContributionDate +1 month.
- Webhook /webhooks/payment: dedupe by payload.id, but Razorpay payloads have NO top-level id (id is in x-razorpay-event-id header) -> every delivery gets random id -> dedupe ineffective. Downstream still idempotent. Fix: use header.
- BUG: retrying a manual payment for the same month (abandoned checkout / failed) hits unique(goalId, month, manual) -> P2002 -> 500. Must reuse existing non-completed row.
- autopay.processor creates "autopay" scheduled contributions + Razorpay orders nobody pays (no mandates). With cron endpoint this would spam orphan orders. Do NOT schedule it in Phase 1.

## Jobs
- BullMQ queues in jobs/queues.ts, worker in jobs/worker.ts (separate process). Render free has no worker -> nothing runs.

## Notifications / push
- notificationsService.enqueue: preference check, idempotencyKey dedupe (findUnique then create; create can race -> P2002), then enqueueNotificationSend.
- enqueueNotificationSend: if Redis configured -> BullMQ queue -> ONLY the (non-existent) worker sends. => In prod NO push is ever delivered (success/failed/kyc). Fix: JOB_RUNNER=inline default -> send inline, catch errors, cron sweep retries unsent.
- processNotification throws on deliverableFailure -> must not bubble into payment completion.
- existing processContributionReminders: no idempotency key, UTC "today", wrong scheduledFor. Replace with installment reminder service.

## Scheme amount rules
- Aura/Dhanam/Crest: fixed amount == monthlyAmountPaise (no partials possible). Crest single payment. Gold Nidhi: flexible deposits >= ₹500 multiples of 500 (partials possible vs monthly target).
- Goal creation: nextContributionDate = startDate; each completion advances +1 month. So paid installment count == completed contributions (fixed schemes).
- Aura due status: calendarMonthsBetween(nextDue, today) >=1 -> contribution_due, >=2 -> discontinued.

## Admin
- Express admin router w/ requireAdminRoles; pages in apps/admin/src/pages, nav in config/navigation.ts + NavIcon map. admin node_modules missing locally -> cannot compile admin.

## Mobile
- goal_detail_screen shows Summary + "Recent contributions" raw status text. API GET /goals/:id returns goal + contributions(24) + redeemable_products.
