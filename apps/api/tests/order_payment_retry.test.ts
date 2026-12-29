/**
 * Order payment retry: a failed attempt keeps the order payable, and a
 * repeated Idempotency-Key reflects the order's current status. Prisma mocked.
 */
process.env.DATABASE_URL ??= "postgresql://postgres:postgres@localhost:5432/moozhayil";
process.env.REDIS_URL ??= "redis://localhost:6379";
process.env.NODE_ENV ??= "test";

for (const [key, value] of Object.entries(process.env)) {
  if (value === "") delete process.env[key];
}

const prismaMock = {
  paymentTransaction: { findFirst: jest.fn(), update: jest.fn(), updateMany: jest.fn() },
  order: { findFirst: jest.fn(), findMany: jest.fn(), update: jest.fn(), updateMany: jest.fn() },
  contribution: { findFirst: jest.fn() },
  $transaction: jest.fn(),
};
jest.mock("../src/db/prisma", () => ({ prisma: prismaMock }));

const withIdempotency = jest.fn();
jest.mock("../src/utils/idempotency", () => ({
  withIdempotency: (...args: unknown[]) => withIdempotency(...args),
}));
jest.mock("../src/jobs/queues", () => ({ enqueueNotificationSend: jest.fn() }));
jest.mock("../src/modules/notifications/notifications.triggers", () => ({
  notifyOrderConfirmed: jest.fn(),
  notifyContributionSuccess: jest.fn(),
  notifyContributionFailed: jest.fn(),
}));

import { applyPaymentFailure } from "../src/modules/payments/payment_completion.service";
import { ordersService } from "../src/modules/orders/orders.service";

function orderRow(status: string) {
  return {
    id: "o-1",
    orderNumber: "MZ-2026-00001",
    userId: "u-1",
    status,
    totalPaise: 100_000,
    makingChargeWaiverPaise: 0,
    auraPlanGoalId: null,
    paymentMethod: "upi",
    goldBalanceUsedGrams: "0.0000",
    createdAt: new Date("2026-12-29T00:00:00Z"),
    items: [],
  };
}

const cachedCreateResponse = {
  order: { id: "o-1", status: "pending_payment" },
  payment_required: true,
  payment_amount_paise: 100_000,
  payment_session_id: "sess",
  payment_url: null,
  razorpay_order_id: "order_rzp_1",
  razorpay_key_id: "rzp_test_key",
  cashfree_order_id: "order_rzp_1",
  cashfree_app_id: null,
};

describe("order payment retry", () => {
  it("does not cancel the order when one Razorpay attempt fails", async () => {
    prismaMock.paymentTransaction.findFirst.mockResolvedValue({
      id: "pt-1",
      type: "order_payment",
      status: "created",
    });

    await applyPaymentFailure("order_rzp_1");

    expect(prismaMock.paymentTransaction.update).toHaveBeenCalledWith({
      where: { id: "pt-1" },
      data: { status: "failed" },
    });
    expect(prismaMock.$transaction).not.toHaveBeenCalled();
    expect(prismaMock.order.update).not.toHaveBeenCalled();
  });

  it("replays the same pending order with its payment details", async () => {
    withIdempotency.mockResolvedValue(cachedCreateResponse);
    prismaMock.order.findFirst.mockResolvedValue(orderRow("pending_payment"));

    const result = await ordersService.create("u-1", "not_started", {} as never, "key-1");

    expect(result.order.status).toBe("pending_payment");
    expect(result.payment_required).toBe(true);
    expect(result.razorpay_order_id).toBe("order_rzp_1");
  });

  it("drops payment details when the replayed order is no longer pending", async () => {
    withIdempotency.mockResolvedValue(cachedCreateResponse);
    prismaMock.order.findFirst.mockResolvedValue(orderRow("cancelled"));

    const result = await ordersService.create("u-1", "not_started", {} as never, "key-1");

    expect(result.order.status).toBe("cancelled");
    expect(result.payment_required).toBe(false);
    expect(result.razorpay_order_id).toBeNull();
  });
});
