import { prisma } from "../../db/prisma";

/**
 * Process KYC webhook events.
 * 
 * IMPORTANT: This processor is currently DISABLED because:
 * 1. The webhook route is commented out in webhooks.routes.ts
 * 2. No KYC provider currently sends webhook events
 * 3. The PAN-only approval path has been removed
 * 
 * This processor will only be re-enabled after:
 * 1. A real KYC provider (Aadhaar/DigiLocker) is integrated
 * 2. Webhook signature verification is tested end-to-end
 * 3. The webhook route is re-enabled
 * 
 * If this processor somehow runs (from an old queued job), it will
 * safely mark the event as failed rather than modifying KYC status.
 */
export async function processKycWebhookEvent(eventId: string): Promise<void> {
  const event = await prisma.webhookEvent.findUnique({
    where: { id: eventId },
  });

  if (!event) {
    return;
  }

  // Safety: Reject processing if webhook route is disabled
  await prisma.webhookEvent.update({
    where: { id: eventId },
    data: {
      status: "failed",
      processedAt: new Date(),
      errorMessage:
        "KYC webhook processor is disabled. Re-enable after provider integration.",
    },
  });

  console.warn(
    `[kyc_webhook.processor] Rejected webhook event ${eventId}. ` +
    "KYC webhook processing is disabled until a real provider is integrated."
  );

  return;

  /* ORIGINAL PROCESSOR CODE - DISABLED
  
  if (!event.signatureValid) {
    return;
  }

  const payload = event.payload as Record<string, unknown>;
  const data =
    payload.data && typeof payload.data === "object"
      ? (payload.data as Record<string, unknown>)
      : payload;

  const userId =
    typeof data.user_id === "string"
      ? data.user_id
      : typeof payload.user_id === "string"
        ? payload.user_id
        : null;

  if (!userId) {
    await prisma.webhookEvent.update({
      where: { id: eventId },
      data: {
        status: "failed",
        processedAt: new Date(),
        errorMessage: "Missing user_id in KYC webhook payload",
      },
    });
    return;
  }

  try {
    switch (event.eventType) {
      case "aadhaar.verified":
        await prisma.kycDocument.updateMany({
          where: { userId },
          data: { aadhaarVerified: true },
        });
        break;
      case "pan.verified":
        await prisma.kycDocument.updateMany({
          where: { userId },
          data: { panVerified: true },
        });
        break;
      case "selfie.verified":
        await prisma.kycDocument.updateMany({
          where: { userId },
          data: { selfieVerified: true },
        });
        break;
      case "kyc.approved": {
        const doc = await prisma.kycDocument.findUnique({ where: { userId } });
        if (doc) {
          const tier = kycService.resolveVerifiedTier(doc);
          await prisma.user.update({
            where: { id: userId },
            data: { kycStatus: tier, kycVerifiedAt: new Date() },
          });
        }
        break;
      }
      case "kyc.rejected":
        await prisma.user.update({
          where: { id: userId },
          data: { kycStatus: "rejected" },
        });
        break;
      default:
        break;
    }

    await prisma.webhookEvent.update({
      where: { id: eventId },
      data: { status: "processed", processedAt: new Date() },
    });
  } catch (error) {
    await prisma.webhookEvent.update({
      where: { id: eventId },
      data: {
        status: "failed",
        processedAt: new Date(),
        errorMessage:
          error instanceof Error ? error.message : "KYC webhook processing failed",
      },
    });
    throw error;
  }
  
  END DISABLED CODE */
}
