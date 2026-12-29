import type { PaymentTransaction } from "@prisma/client";
import Decimal from "decimal.js";
import { prisma } from "../../db/prisma";
import { contributionsService } from "../contributions/contributions.service";
import { confirmInventoryForOrder, releaseInventoryForOrder } from "../inventory/inventory.service";
import { goldLedgerService } from "../gold_ledger/gold_ledger.service";
import { goldBalanceService } from "../gold_ledger/gold_balance.service";
import { notifyOrderConfirmed } from "../notifications/notifications.triggers";
import { formatPaise } from "../../utils/money";
import { logger } from "../../utils/logger";
import { writeAuditLog } from "../../utils/audit";

export async function applyPaymentCapture(input: {
  paymentTransactionId: string;
  providerPaymentId?: string;
  finalStatus?: "captured" | "reconciled";
}): Promise<void> {
  const paymentTx = await prisma.paymentTransaction.findUnique({
    where: { id: input.paymentTransactionId },
  });

  if (!paymentTx) {
    return;
  }

  const alreadySettled =
    paymentTx.status === "captured" ||
    paymentTx.status === "reconciled" ||
    paymentTx.status === "refunded";

  if (!alreadySettled) {
    await prisma.paymentTransaction.update({
      where: { id: paymentTx.id },
      data: {
        status: input.finalStatus ?? "captured",
        providerPaymentId:
          input.providerPaymentId ?? paymentTx.providerPaymentId,
      },
    });
  }

  await completePaymentSideEffects({
    ...paymentTx,
    status: input.finalStatus ?? "captured",
    providerPaymentId:
      input.providerPaymentId ?? paymentTx.providerPaymentId,
  });
}

export async function applyPaymentFailure(providerOrderId: string): Promise<void> {
  const paymentTx = await prisma.paymentTransaction.findFirst({
    where: { providerOrderId },
  });

  if (!paymentTx) {
    return;
  }

  if (
    paymentTx.status === "captured" ||
    paymentTx.status === "reconciled" ||
    paymentTx.status === "refunded"
  ) {
    return;
  }

  await prisma.paymentTransaction.update({
    where: { id: paymentTx.id },
    data: { status: "failed" },
  });

  if (paymentTx.type === "goal_contribution") {
    const contribution = await prisma.contribution.findFirst({
      where: { paymentTransactionId: paymentTx.id },
    });

    if (contribution && contribution.status !== "payment_failed") {
      await contributionsService.failContribution(contribution.id);
    }

    return;
  }

  // order_payment: do NOT cancel the order here. Razorpay fires payment.failed
  // for each failed attempt, and the customer can retry the same provider order
  // (the app reopens checkout with the same razorpay_order_id). Cancelling here
  // released stock and left a later successful retry captured against a
  // cancelled order. The order stays pending_payment until the reservation
  // window ends; processExpiredPendingOrders then cancels it.
}

async function completePaymentSideEffects(
  paymentTx: PaymentTransaction,
): Promise<void> {
  if (paymentTx.type === "order_payment") {
    const order = await prisma.order.findFirst({
      where: { paymentTransactionId: paymentTx.id },
    });

    if (order) {
      await prisma.$transaction(async (tx) => {
        await confirmInventoryForOrder(order.id, tx);
        await tx.order.updateMany({
          where: {
            id: order.id,
            status: "pending_payment",
          },
          data: { status: "confirmed" },
        });
      });
    }

    const orders = await prisma.order.findMany({
      where: { paymentTransactionId: paymentTx.id },
    });

    for (const order of orders) {
      if (order.status === "cancelled") {
        // Money captured after the payment window closed (late retry). Never
        // revive silently (stock was released); flag for admin refund/fulfil.
        logger.error("Captured order payment for a cancelled order", {
          paymentTransactionId: paymentTx.id,
          orderId: order.id,
        });
        await writeAuditLog({
          actorType: "system",
          action: "orphan_order_payment",
          entityType: "payment_transaction",
          entityId: paymentTx.id,
          after: {
            order_id: order.id,
            provider_order_id: paymentTx.providerOrderId,
            provider_payment_id: paymentTx.providerPaymentId,
            amount_paise: paymentTx.amountPaise,
            user_id: paymentTx.userId,
          },
        });
        continue;
      }
      if (order.status === "confirmed") {
        await notifyOrderConfirmed({
          userId: order.userId,
          orderId: order.id,
          orderNumber: order.orderNumber,
          totalDisplay: formatPaise(order.totalPaise),
        });
      }
    }

    return;
  }

  if (paymentTx.type === "goal_contribution") {
    const contribution = await prisma.contribution.findFirst({
      where: { paymentTransactionId: paymentTx.id },
    });

    if (contribution && contribution.status !== "completed") {
      await contributionsService.completeContribution({
        contributionId: contribution.id,
      });
    }

    if (!contribution) {
      // Money was captured on an order that no longer backs a contribution
      // (e.g. a retired retry order). Never credit blindly; flag for admin.
      logger.error("Captured contribution payment has no contribution", {
        paymentTransactionId: paymentTx.id,
        providerOrderId: paymentTx.providerOrderId,
      });
      await writeAuditLog({
        actorType: "system",
        action: "orphan_contribution_payment",
        entityType: "payment_transaction",
        entityId: paymentTx.id,
        after: {
          provider_order_id: paymentTx.providerOrderId,
          provider_payment_id: paymentTx.providerPaymentId,
          amount_paise: paymentTx.amountPaise,
          user_id: paymentTx.userId,
        },
      });
    }
  }
}

export async function applyPaymentCaptureByProviderOrder(input: {
  providerOrderId: string;
  providerPaymentId?: string;
  providerAmountPaise?: number;
  finalStatus?: "captured" | "reconciled";
}): Promise<void> {
  const paymentTx = await prisma.paymentTransaction.findFirst({
    where: { providerOrderId: input.providerOrderId },
  });

  if (!paymentTx) {
    return;
  }

  if (
    input.providerAmountPaise != null &&
    input.providerAmountPaise !== paymentTx.amountPaise
  ) {
    return;
  }

  await applyPaymentCapture({
    paymentTransactionId: paymentTx.id,
    providerPaymentId: input.providerPaymentId,
    finalStatus: input.finalStatus,
  });
}

export async function expirePendingOrderForPayment(
  paymentTransactionId: string,
  reason: string,
): Promise<boolean> {
  const order = await prisma.order.findFirst({
    where: {
      paymentTransactionId,
      status: "pending_payment",
    },
  });

  if (!order) {
    return false;
  }

  const now = new Date();

  await prisma.$transaction(async (tx) => {
    await releaseInventoryForOrder(order.id, "expired", tx);

    const goldUsed = new Decimal(order.goldBalanceUsedGrams.toString());
    if (goldUsed.gt(0)) {
      await goldLedgerService.postRefundCredit({
        userId: order.userId,
        orderId: order.id,
        gramsDelta: goldUsed,
        amountPaise: order.totalPaise,
        goldRatePerGramPaise: order.goldRateAtOrderPaise,
        tx,
      });
    }

    await tx.order.update({
      where: { id: order.id },
      data: {
        status: "cancelled",
        cancelledAt: now,
        cancellationReason: reason,
      },
    });

    await tx.paymentTransaction.updateMany({
      where: {
        id: paymentTransactionId,
        status: { in: ["created", "pending", "failed"] },
      },
      data: { status: "failed" },
    });
  });

  if (new Decimal(order.goldBalanceUsedGrams.toString()).gt(0)) {
    await goldBalanceService.refreshSnapshot(order.userId, "refund");
  }

  return true;
}
