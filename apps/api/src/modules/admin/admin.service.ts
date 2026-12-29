import type { KycStatus } from "@prisma/client";
import { prisma } from "../../db/prisma";
import { AppError } from "../../middleware/error.middleware";
import { writeAuditLog } from "../../utils/audit";
import { openKycSelfieStream } from "../../utils/kyc_storage";
import { kycService } from "../kyc/kyc.service";
import { notifyKycRejected, notifyKycVerified } from "../notifications/notifications.triggers";
import type { ApproveKycInput, RejectKycInput } from "./admin.schema";

export class AdminService {
  async listKycReviews() {
    const pending = await prisma.user.findMany({
      where: { kycStatus: "in_review" },
      select: {
        id: true,
        name: true,
        phone: true,
        kycStatus: true,
        kycDocument: {
          select: {
            submittedAt: true,
            aadhaarVerified: true,
            panVerified: true,
            selfieVerified: true,
            selfieS3Key: true,
            nomineeName: true,
            nomineeRelationship: true,
            additionalDocumentS3Key: true,
            additionalDocumentType: true,
            additionalDocumentVerified: true,
          },
        },
      },
      orderBy: { updatedAt: "asc" },
    });

    const verified = await prisma.user.findMany({
      where: {
        kycStatus: { in: ["basic_verified", "enhanced_verified"] },
        deletedAt: null,
      },
      select: {
        id: true,
        name: true,
        phone: true,
        kycStatus: true,
        kycVerifiedAt: true,
        kycDocument: { select: { panVerified: true, aadhaarVerified: true } },
      },
      orderBy: { kycVerifiedAt: { sort: "desc", nulls: "last" } },
      take: 200,
    });

    return {
      verified: verified.map((user) => ({
        user_id: user.id,
        name: user.name,
        phone: user.phone,
        kyc_status: user.kycStatus,
        verified_at: user.kycVerifiedAt?.toISOString() ?? null,
        pan_verified: user.kycDocument?.panVerified ?? false,
        aadhaar_verified: user.kycDocument?.aadhaarVerified ?? false,
      })),
      reviews: pending.map((user) => ({
        user_id: user.id,
        name: user.name,
        phone: user.phone,
        kyc_status: user.kycStatus,
        submitted_at: user.kycDocument?.submittedAt?.toISOString() ?? null,
        aadhaar_verified: user.kycDocument?.aadhaarVerified ?? false,
        pan_verified: user.kycDocument?.panVerified ?? false,
        selfie_verified: user.kycDocument?.selfieVerified ?? false,
        selfie_preview_available: Boolean(user.kycDocument?.selfieS3Key),
        nominee_name: user.kycDocument?.nomineeName ?? null,
        nominee_relationship: user.kycDocument?.nomineeRelationship ?? null,
        additional_document_s3_key: user.kycDocument?.additionalDocumentS3Key ?? null,
        additional_document_type: user.kycDocument?.additionalDocumentType ?? null,
        additional_document_verified:
          user.kycDocument?.additionalDocumentVerified ?? false,
      })),
    };
  }

  async getKycSelfieStream(userId: string): Promise<{
    stream: NodeJS.ReadableStream;
    contentType: string;
  }> {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: {
        kycDocument: {
          select: { selfieS3Key: true },
        },
      },
    });

    const selfieKey = user?.kycDocument?.selfieS3Key;
    if (!selfieKey) {
      throw new AppError(404, "NOT_FOUND", "Selfie not available");
    }

    const stream = await openKycSelfieStream(selfieKey);
    if (!stream) {
      throw new AppError(404, "NOT_FOUND", "Selfie file not found");
    }

    return {
      stream,
      contentType: selfieKey.endsWith(".png") ? "image/png" : "image/jpeg",
    };
  }

  async getKycDocumentStream(userId: string): Promise<{
    stream: NodeJS.ReadableStream;
    contentType: string;
  }> {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: {
        kycDocument: {
          select: { additionalDocumentS3Key: true },
        },
      },
    });

    const docKey = user?.kycDocument?.additionalDocumentS3Key;
    if (!docKey) {
      throw new AppError(404, "NOT_FOUND", "Document not available");
    }

    // Use same S3 storage utility
    const stream = await openKycSelfieStream(docKey);
    if (!stream) {
      throw new AppError(404, "NOT_FOUND", "Document file not found");
    }

    // Determine content type from file extension
    let contentType = "application/octet-stream";
    if (docKey.endsWith(".pdf")) {
      contentType = "application/pdf";
    } else if (docKey.endsWith(".png")) {
      contentType = "image/png";
    } else if (docKey.endsWith(".jpg") || docKey.endsWith(".jpeg")) {
      contentType = "image/jpeg";
    }

    return { stream, contentType };
  }

  async approveKyc(
    userId: string,
    adminId: string,
    input: ApproveKycInput = {},
    requestId?: string,
    ipAddress?: string,
  ) {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: { kycDocument: true },
    });

    if (!user?.kycDocument) {
      throw new AppError(404, "NOT_FOUND", "KYC submission does not exist");
    }

    if (user.kycStatus !== "in_review") {
      throw new AppError(409, "CONFLICT", "KYC is not pending review");
    }

    const doc = user.kycDocument;
    const hasDocument = Boolean(doc.additionalDocumentS3Key);
    const documentVerified = hasDocument && input.document_verified === true;

    // Admin approval does NOT bypass the ownership verification requirement.
    // Launch KYC path: verified PAN + nominee details + the supporting document
    // confirmed by the reviewer (document_verified: true). Aadhaar is optional;
    // a legacy Aadhaar-verified user still resolves via resolveVerifiedTier.
    let nextStatus: KycStatus;
    if (doc.panVerified && !doc.aadhaarVerified && documentVerified) {
      if (!doc.nomineeName?.trim() || !doc.nomineeRelationship?.trim()) {
        throw new AppError(
          422,
          "UNPROCESSABLE",
          "Cannot approve: nominee details are missing from this submission.",
        );
      }
      nextStatus = "basic_verified";
    } else {
      try {
        nextStatus = kycService.resolveVerifiedTier(doc);
      } catch (error) {
        if (error instanceof AppError && error.statusCode === 422) {
          if (doc.panVerified && !doc.aadhaarVerified && hasDocument) {
            throw new AppError(
              422,
              "UNPROCESSABLE",
              "Open the customer's uploaded document and confirm it is valid before approving.",
            );
          }
          // Re-throw with admin-specific guidance
          throw new AppError(
            422,
            "UNPROCESSABLE",
            "Cannot approve: the customer needs a verified PAN plus nominee " +
              "details and a supporting document for you to check.",
          );
        }
        throw error;
      }
    }

    const now = new Date();
    const before = { kyc_status: user.kycStatus };

    await prisma.$transaction(async (tx) => {
      await tx.user.update({
        where: { id: userId },
        data: {
          kycStatus: nextStatus,
          kycVerifiedAt: now,
        },
      });

      await tx.kycDocument.update({
        where: { userId },
        data: {
          reviewedAt: now,
          reviewerId: adminId,
          rejectionReason: null,
          ...(documentVerified ? { additionalDocumentVerified: true } : {}),
        },
      });
    });

    await writeAuditLog({
      actorType: "admin",
      actorId: adminId,
      action: "kyc_approved",
      entityType: "user",
      entityId: userId,
      before,
      after: {
        kyc_status: nextStatus,
        document_verified: documentVerified,
      },
      requestId,
      ipAddress,
    });

    await notifyKycVerified({ userId });

    return {
      success: true,
      kyc_status: nextStatus,
    };
  }

  async rejectKyc(
    userId: string,
    adminId: string,
    input: RejectKycInput,
    requestId?: string,
    ipAddress?: string,
  ) {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });

    if (!user) {
      throw new AppError(404, "NOT_FOUND", "User does not exist");
    }

    if (user.kycStatus !== "in_review") {
      throw new AppError(409, "CONFLICT", "KYC is not pending review");
    }

    const now = new Date();
    const before = { kyc_status: user.kycStatus };

    await prisma.$transaction(async (tx) => {
      await tx.user.update({
        where: { id: userId },
        data: { kycStatus: "rejected" },
      });

      await tx.kycDocument.update({
        where: { userId },
        data: {
          reviewedAt: now,
          reviewerId: adminId,
          rejectionReason: input.reason,
        },
      });
    });

    await writeAuditLog({
      actorType: "admin",
      actorId: adminId,
      action: "kyc_rejected",
      entityType: "user",
      entityId: userId,
      before,
      after: { kyc_status: "rejected" },
      reason: input.reason,
      requestId,
      ipAddress,
    });

    await notifyKycRejected({ userId, reason: input.reason });

    return {
      success: true,
      kyc_status: "rejected" as const,
    };
  }
}

export const adminService = new AdminService();
