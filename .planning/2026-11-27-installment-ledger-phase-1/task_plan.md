# Task Plan: Installment ledger, push reminders, cron endpoint, admin visibility (Phase 1)

## Goal
Customers see a DB-driven month-by-month installment ledger (Paid/Due/Upcoming/Missed) with receipts; idempotent IST push reminders fire from a secret-protected cron endpoint (cron-job.org); admin CRM shows installment status, failed payments, overdue accounts and reminder history. No change to the payment capture flow beyond idempotency hardening. Phase 2 (UPI AutoPay) = audit only.

## Next Step
Mobile: parse `installments` in goal detail model; ledger section + receipt sheet in goal_detail_screen using existing components.

## Current Phase
Phase 3

## Phases

### Phase 1: Audit
- [x] Schema + payment completion + webhook idempotency
- [x] Notifications/FCM + reminder processor + queues
- [x] Admin CRM goal/plan pages; mobile goal detail
- [ ] Razorpay recurring audit (Phase 2 requirements) -> do in delivery
- [x] Record in findings.md
- **Status:** complete

### Phase 2: Design
- [x] Installment ledger model (computed from schedule + contributions vs stored table)
- [x] Reminder idempotency table/keys, IST schedule
- [x] Cron endpoint + secret + run log
- **Status:** complete

### Phase 3: Implementation
- [x] Prisma schema + migration (none needed)
- [x] Backend services, endpoints, cron
- [ ] Mobile ledger UI + receipts
- [ ] Admin CRM views
- **Status:** in_progress

### Phase 4: Testing & Verification
- [ ] Unit tests: ledger, reminders, cron auth, duplicate webhooks
- [ ] tsc API + admin, dart analyze
- **Status:** pending

### Phase 5: Delivery
- [ ] Deployment/config steps, manual interventions, Phase 2 audit report
- **Status:** pending

## Decisions Made
| Decision | Rationale |
|----------|-----------|
| cron-job.org + secret HTTP endpoint | User: no recurring infra cost; keep job runner modular |
| Push only, channel-extensible | User instruction |
| Ledger computed from DB rows (goal schedule + contributions + payment_transactions), no new table | Single source of truth; no drift/backfill; completion already advances schedule. Partial only possible for Gold Nidhi |
| Cron run log + reminder history reuse audit_logs / notifications tables | No schema migration needed (prod has had migration drift) |
| JOB_RUNNER env (inline default, worker later) | Modular migration path to BullMQ worker |
| Do not schedule autopay.processor | Creates orphan Razorpay orders without mandates (Phase 2) |
| Reminder idempotency key installment_reminder:{goal}:{due}:{kind} on notifications.idempotency_key | Existing unique column |

## Errors Encountered
| Error | Resolution |
|-------|------------|
| Local Postgres initdb: shmget not permitted (sandbox) | Used mocked-Prisma unit tests; DB integration suites run in CI only |
| logger throws when env invalid in unit test | Set DATABASE_URL/REDIS_URL in test |
