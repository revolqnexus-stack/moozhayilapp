# Installments Phase 1 + UPI AutoPay (Phase 2) audit

## Phase 1: what shipped

- **Ledger** (`apps/api/src/modules/installments/installment_ledger.ts`): built from DB rows only (goal schedule + contributions + payment transactions). An installment is Paid only when its contribution is `completed`, which the server sets after Razorpay signature verification, a signed webhook, or an admin showroom entry. Statuses: paid, partially_paid (Gold Nidhi), processing, due (≤3 days), overdue, upcoming, missed, cancelled.
- **Receipts**: receipt number `MZ-<IST date>-<id>`, amount, grams, rate, paid-at, channel (app/showroom), Razorpay payment ID.
- **Reminders** (`installment_reminders.ts`, `installments.service.ts`): IST dates. 3–1 days before, due day, 2 days after, 7 days after (Aura gets the "two missed months closes the plan" warning). Gold Nidhi: nudge on days 1–5 and 25+ if nothing was deposited that month. Idempotency key `installment_reminder:<goal>:<due date>:<kind>` on `notifications.idempotency_key` (unique). No reminders while a payment is confirming. Respects the customer's contribution notification setting.
- **Scheduler** (`modules/scheduler`): `POST /v1/internal/cron/daily` and `/frequent`, `Authorization: Bearer <CRON_SECRET>`, constant-time compare, overlap lock, every run logged to `audit_logs` (`cron_run`). `JOB_RUNNER=inline` (default) sends push in-process; `worker` hands off to BullMQ later with no task changes.
- **Payment fixes**: Razorpay webhook dedupe now uses the `X-Razorpay-Event-Id` header (the body has no id, so duplicates were never caught); `X-Razorpay-Signature` header read; captured amount checked against the order; a capture after a failed attempt now credits gold instead of being refused; retrying a payment for the same month reuses the row instead of crashing on the unique key; captured money with no matching installment is flagged (`orphan_contribution_payment`) instead of credited.
- **Push delivery**: previously every notification was queued in Redis for a worker that is not deployed, so no push was ever sent. Now sent inline, retried by the 15-minute sweep.
- **Not scheduled**: the legacy `autopay` job. Without mandates it only creates unpayable Razorpay orders; it is now a no-op in live mode.

## Phase 2 audit: UPI AutoPay with Razorpay

### What exists today
- Razorpay client (`payments/razorpay.client.ts`): one-time `POST /orders`, capture, refund, webhook + checkout signature checks. No customers, tokens, subscriptions or mandates.
- `PaymentMethod` table has `isAutopayEnabled` and `providerToken`, but nothing creates a mandate or charges a token. Its default provider is `cashfree` (leftover from the Cashfree migration).
- `Contribution.type = autopay` and the `autopay` job exist but cannot charge anyone.

### What Razorpay needs (confirm with Razorpay before building)
1. **Account approval**: Recurring Payments / UPI AutoPay must be enabled on the live account (Dashboard → Subscriptions, or a support request). Not assumed enabled.
2. **Choose a model**:
   - *Subscriptions API* (Plans + Subscriptions): Razorpay schedules and charges; fits fixed Aura/Dhanam amounts.
   - *Recurring payments with tokens* (Customer → order with `customer_id` + `recurring` token → charge later via `/payments/create/recurring`): we keep control of timing; fits our existing ledger and Gold Nidhi.
3. **Mandate limits**: UPI AutoPay mandates without an extra auth per debit have an RBI cap (₹15,000 per debit for most categories at the time of the original framework; check Razorpay's current limit). Aura plans above the cap (e.g. ₹32,000/month) need per-debit customer authentication or another method (e-NACH / card).
4. **Pre-debit notification**: RBI requires notifying the customer at least 24 hours before each debit. Razorpay sends one for UPI AutoPay; our reminders must not contradict it.
5. **Webhooks to add**: `subscription.*` or `token.*` (confirmed / cancelled / paused), and `payment.captured`/`payment.failed` with the recurring flag. Each must map to the same `completeContribution` path so idempotency holds.
6. **Data model**: store mandate/token id, status, max amount, frequency and expiry per goal; cancel the mandate when a plan is closed or discontinued.
7. **App**: mandate setup screen after plan start, manage/cancel mandate, show "AutoPay on" in the schedule.

### Decision needed before Phase 2
Which model (Subscriptions vs tokens), and how to handle plans above the UPI AutoPay per-debit cap.

## Manual setup (Phase 1)

1. Render (`moozhayilapp-prod`) env: `CRON_SECRET=<openssl rand -hex 32>`, `JOB_RUNNER=inline`.
2. cron-job.org, two jobs, method POST, header `Authorization: Bearer <CRON_SECRET>`:
   - `https://moozhayilapp-prod.onrender.com/v1/internal/cron/daily`, daily 09:00, timezone Asia/Kolkata.
   - `https://moozhayilapp-prod.onrender.com/v1/internal/cron/frequent`, every 15 minutes.
   Set request timeout to the maximum; Render free instances can take ~50 s to wake.
3. Razorpay Dashboard → Webhooks: URL `https://moozhayilapp-prod.onrender.com/v1/webhooks/payment`, events `payment.captured`, `payment.failed`, `refund.processed`, secret = `RAZORPAY_WEBHOOK_SECRET`.
4. Check the admin CRM → Installments → Scheduler panel shows a run after the first cron call.
