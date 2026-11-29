/**
 * Payment verification and idempotency, with Prisma mocked (no DB needed).
 * Covers: duplicate Razorpay webhooks, failed-then-captured attempts, retry of
 * a manual payment for the same month, and duplicate reminder sends.
 */
import { Prisma } from "@prisma/client";

process.env.DATABASE_URL ??= "postgresql://postgres:postgres@localhost:5432/moozhayil";
process.env.REDIS_URL ??= "redis://localhost:6379";
process.env.NODE_ENV ??= "test";

const prismaMock = {
  webhookEvent: { findUnique: jest.fn(), update: jest.fn(), create: jest.fn() },
  paymentTransaction: { findUnique: jest.fn(), findFirst: jest.fn(), update: jest.fn() },
  contribution: {
    findUnique: jest.fn(),
    findFirst: jest.fn(),
    findUniqueOrThrow: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    updateMany: jest.fn(),
  },
  goal: { update: jest.fn() },
  notification: { findUnique: jest.fn(), create: jest.fn() },
  notificationPreference: { upsert: jest.fn() },
  order: { findFirst: jest.fn(), findMany: jest.fn() },
  $transaction: jest.fn(),
};

jest.mock("../src/db/prisma", () => ({ prisma: prismaMock }));

const processPaymentWebhookEvent = jest.fn();
jest.mock("../src/jobs/processors/payment_webhook.processor", () => ({
  processPaymentWebhookEvent: (...args: unknown[]) => processPaymentWebhookEvent(...args),
}));
jest.mock("../src/jobs/processors/kyc_webhook.processor", () => ({ processKycWebhookEvent: jest.fn() }));
jest.mock("../src/jobs/processors/gold_rate_webhook.processor", () => ({ processGoldRateWebhookEvent: jest.fn() }));

const verifyWebhookSignature = jest.fn();
jest.mock("../src/modules/payments/payment_provider.client", () => ({
  paymentProviderClient: {
    verifyWebhookSignature: (...args: unknown[]) => verifyWebhookSignature(...args),
    createOrder: jest.fn(),
  },
}));

const postContributionCredit = jest.fn();
jest.mock("../src/modules/gold_ledger/gold_ledger.service", () => ({
  goldLedgerService: { postContributionCredit: (...args: unknown[]) => postContributionCredit(...args) },
}));
jest.mock("../src/modules/gold_ledger/gold_balance.service", () => ({
  goldBalanceService: { refreshSnapshot: jest.fn() },
}));
jest.mock("../src/modules/contributions/milestones.service", () => ({ detectMilestones: jest.fn() }));
jest.mock("../src/modules/contributions/goal_completion.service", () => ({ evaluateGoalCompletion: jest.fn() }));
jest.mock("../src/modules/referrals/referrals.service", () => ({
  referralsService: { processRewardForFirstContribution: jest.fn() },
}));
const notifyContributionSuccess = jest.fn();
jest.mock("../src/modules/notifications/notifications.triggers", () => ({
  notifyContributionSuccess: (...args: unknown[]) => notifyContributionSuccess(...args),
  notifyContributionFailed: jest.fn(),
  notifyOrderConfirmed: jest.fn(),
}));
const writeAuditLog = jest.fn();
jest.mock("../src/utils/audit", () => ({ writeAuditLog: (...args: unknown[]) => writeAuditLog(...args) }));
jest.mock("../src/jobs/queues", () => ({ enqueueNotificationSend: jest.fn() }));

import { webhooksService } from "../src/modules/webhooks/webhooks.service";
import { contributionsService } from "../src/modules/contributions/contributions.service";
import { applyPaymentCapture } from "../src/modules/payments/payment_completion.service";
import { notificationsService } from "../src/modules/notifications/notifications.service";

const goal = {
  id: "g-1",
  userId: "u-1",
  name: "Wedding",
  schemeType: "aura",
  status: "active",
  targetGrams: null,
  nextContributionDate: new Date("2026-11-01T00:00:00Z"),
};

function contributionRow(status: string) {
  return {
    id: "c-1",
    goalId: "g-1",
    userId: "u-1",
    amountPaise: 3_200_000,
    goldRatePerGramPaise: 624_000,
    status,
    paymentTransactionId: "tx-1",
    goal,
  };
}

beforeEach(() => {
  jest.clearAllMocks();
  prismaMock.$transaction.mockImplementation(async (fn: (tx: typeof prismaMock) => unknown) => fn(prismaMock));
});

describe("Razorpay webhook dedupe", () => {
  it("uses the x-razorpay-event-id header and processes a redelivered event once", async () => {
    verifyWebhookSignature.mockReturnValue(true);
    prismaMock.webhookEvent.findUnique.mockResolvedValueOnce(null).mockResolvedValueOnce({ id: "we-1" });
    prismaMock.webhookEvent.create.mockResolvedValue({ id: "we-1" });

    const payload = { event: "payment.captured", payload: { payment: { entity: { order_id: "order_1", id: "pay_1", amount: 3_200_000 } } } };
    const first = await webhooksService.ingestPaymentWebhook({ rawBody: "{}", signature: "sig", timestamp: undefined, eventId: "evt_abc", payload });
    const second = await webhooksService.ingestPaymentWebhook({ rawBody: "{}", signature: "sig", timestamp: undefined, eventId: "evt_abc", payload });

    expect(first.duplicate).toBe(false);
    expect(second.duplicate).toBe(true);
    expect(processPaymentWebhookEvent).toHaveBeenCalledTimes(1);
    expect(prismaMock.webhookEvent.findUnique).toHaveBeenCalledWith(
      expect.objectContaining({ where: { provider_providerEventId: { provider: "razorpay", providerEventId: "evt_abc" } } }),
    );
  });

  it("stores but never processes an event with a bad signature", async () => {
    verifyWebhookSignature.mockReturnValue(false);
    prismaMock.webhookEvent.findUnique.mockResolvedValue(null);
    prismaMock.webhookEvent.create.mockResolvedValue({ id: "we-2" });
    await webhooksService.ingestPaymentWebhook({ rawBody: "{}", signature: "bad", timestamp: undefined, eventId: "evt_x", payload: {} });
    expect(processPaymentWebhookEvent).not.toHaveBeenCalled();
    expect(prismaMock.webhookEvent.create).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ signatureValid: false, status: "failed" }) }),
    );
  });
});

describe("contribution completion", () => {
  it("credits gold for a capture that arrives after a failed attempt on the same order", async () => {
    prismaMock.contribution.findUnique.mockResolvedValue(contributionRow("payment_failed"));
    prismaMock.contribution.updateMany.mockResolvedValue({ count: 1 });
    prismaMock.contribution.findUniqueOrThrow.mockResolvedValue({ ...contributionRow("completed") });

    await contributionsService.completeContribution({ contributionId: "c-1" });

    expect(prismaMock.contribution.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: "c-1", status: { in: expect.arrayContaining(["payment_failed"]) } },
      }),
    );
    expect(postContributionCredit).toHaveBeenCalledTimes(1);
    expect(notifyContributionSuccess).toHaveBeenCalledWith(expect.objectContaining({ amountDisplay: expect.any(String) }));
  });

  it("does nothing on a second completion (no double credit)", async () => {
    prismaMock.contribution.findUnique.mockResolvedValue(contributionRow("completed"));
    await contributionsService.completeContribution({ contributionId: "c-1" });
    expect(prismaMock.contribution.updateMany).not.toHaveBeenCalled();
    expect(postContributionCredit).not.toHaveBeenCalled();
  });

  it("does not credit when a concurrent completion already won the race", async () => {
    prismaMock.contribution.findUnique
      .mockResolvedValueOnce(contributionRow("pending_payment"))
      .mockResolvedValueOnce(contributionRow("completed"));
    prismaMock.contribution.updateMany.mockResolvedValue({ count: 0 });
    await contributionsService.completeContribution({ contributionId: "c-1" });
    expect(postContributionCredit).not.toHaveBeenCalled();
  });

  it("flags a captured payment with no contribution instead of crediting", async () => {
    prismaMock.paymentTransaction.findUnique.mockResolvedValue({
      id: "tx-9",
      type: "goal_contribution",
      status: "failed",
      providerOrderId: "order_old",
      providerPaymentId: null,
      amountPaise: 100,
      userId: "u-1",
    });
    prismaMock.contribution.findFirst.mockResolvedValue(null);
    await applyPaymentCapture({ paymentTransactionId: "tx-9", providerPaymentId: "pay_9" });
    expect(postContributionCredit).not.toHaveBeenCalled();
    expect(writeAuditLog).toHaveBeenCalledWith(expect.objectContaining({ action: "orphan_contribution_payment" }));
  });
});

describe("manual payment retry for the same month", () => {
  const svc = contributionsService as unknown as {
    upsertManualContributionForRetry: (input: Record<string, unknown>) => Promise<unknown>;
  };
  const input = {
    goalId: "g-1",
    userId: "u-1",
    amountPaise: 3_200_000,
    goldRatePerGramPaise: 624_000,
    contributionMonth: new Date("2026-11-01T00:00:00Z"),
    paymentMethodId: null,
  };

  it("reuses the existing Razorpay order after an abandoned or failed attempt", async () => {
    prismaMock.contribution.findFirst.mockResolvedValue({
      id: "c-1",
      amountPaise: 3_200_000,
      status: "payment_failed",
      paymentTransaction: { id: "tx-1", status: "failed" },
    });
    prismaMock.contribution.update.mockResolvedValue({ id: "c-1", status: "pending_payment" });

    await svc.upsertManualContributionForRetry(input);

    expect(prismaMock.contribution.create).not.toHaveBeenCalled();
    expect(prismaMock.paymentTransaction.update).toHaveBeenCalledWith({ where: { id: "tx-1" }, data: { status: "created" } });
    expect(prismaMock.contribution.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ status: "pending_payment" }) }),
    );
  });

  it("refuses to start a second payment while one is being confirmed", async () => {
    prismaMock.contribution.findFirst.mockResolvedValue({
      id: "c-1",
      amountPaise: 3_200_000,
      status: "pending_payment",
      paymentTransaction: { id: "tx-1", status: "authorized" },
    });
    await expect(svc.upsertManualContributionForRetry(input)).rejects.toMatchObject({ statusCode: 409 });
  });

  it("refuses to pay an installment that is already paid", async () => {
    prismaMock.contribution.findFirst.mockResolvedValue({ id: "c-1", amountPaise: 3_200_000, status: "completed", paymentTransaction: null });
    await expect(svc.upsertManualContributionForRetry(input)).rejects.toMatchObject({ statusCode: 409 });
  });

  it("retires the old order when the amount changed", async () => {
    prismaMock.contribution.findFirst.mockResolvedValue({
      id: "c-1",
      amountPaise: 100_000,
      status: "pending_payment",
      paymentTransaction: { id: "tx-1", status: "created" },
    });
    prismaMock.contribution.update.mockResolvedValue({ id: "c-1" });
    await svc.upsertManualContributionForRetry(input);
    expect(prismaMock.paymentTransaction.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ failureCode: "superseded", idempotencyKey: "contribution_payment:c-1:superseded:tx-1" }),
      }),
    );
    expect(prismaMock.contribution.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ paymentTransactionId: null, amountPaise: 3_200_000 }) }),
    );
  });
});

describe("notification idempotency", () => {
  const base = {
    userId: "u-1",
    type: "contribution_due" as const,
    templateKey: "installment_due_today",
    variables: { goal_name: "Wedding", amount_display: "₹32,000" },
    idempotencyKey: "installment_reminder:g-1:2026-11-01:due_today",
  };

  beforeEach(() => {
    prismaMock.notificationPreference.upsert.mockResolvedValue({ contributionsEnabled: true, pushEnabled: true });
  });

  it("does not create a second reminder for the same key", async () => {
    prismaMock.notification.findUnique.mockResolvedValue({ id: "n-1" });
    const result = await notificationsService.enqueueOnce(base);
    expect(result).toEqual({ created: false, skippedByPreference: false });
    expect(prismaMock.notification.create).not.toHaveBeenCalled();
  });

  it("treats a unique-key race as already sent", async () => {
    prismaMock.notification.findUnique.mockResolvedValueOnce(null).mockResolvedValueOnce(null).mockResolvedValueOnce({ id: "n-1" });
    prismaMock.notification.create.mockRejectedValue(
      new Prisma.PrismaClientKnownRequestError("dup", { code: "P2002", clientVersion: "test" }),
    );
    const result = await notificationsService.enqueueOnce(base);
    expect(result.created).toBe(false);
  });

  it("creates the reminder once when it is new", async () => {
    prismaMock.notification.findUnique.mockResolvedValue(null);
    prismaMock.notification.create.mockResolvedValue({ id: "n-2", title: "Installment due today" });
    const result = await notificationsService.enqueueOnce(base);
    expect(result).toEqual({ created: true, skippedByPreference: false });
  });

  it("respects the customer's contribution notification preference", async () => {
    prismaMock.notificationPreference.upsert.mockResolvedValue({ contributionsEnabled: false });
    prismaMock.notification.findUnique.mockResolvedValue(null);
    const result = await notificationsService.enqueueOnce(base);
    expect(result).toEqual({ created: false, skippedByPreference: true });
  });
});
