import type { KycStatus } from "@prisma/client";
import { prisma } from "../../db/prisma";
import { loadEnv } from "../../config/env";
import {
  KYC_AADHAAR_OTP_TTL_SECONDS,
  KYC_ESTIMATED_REVIEW_MINUTES,
  KYC_MAX_AADHAAR_OTP_ATTEMPTS,
  KYC_MAX_REJECTIONS_BEFORE_ESCALATION,
  KYC_RESUBMISSION_COOLDOWN_HOURS,
  KYC_SELFIE_MAX_BYTES,
} from "../../config/kyc.constants";
import { AppError } from "../../middleware/error.middleware";
import { writeAuditLog } from "../../utils/audit";
import {
  decryptSensitive,
  encryptSensitive,
  panHmac,
  randomOtp,
  safeCompare,
  sha256,
} from "../../utils/crypto";
import { checkPanRateLimit } from "../../utils/pan_rate_limit";
import {
  detectKycDocumentKind,
  storeKycDocument,
  storeKycSelfie,
} from "../../utils/kyc_storage";
import { namesMatch } from "../../utils/name_match";
import { maskName, maskPan } from "../../utils/pii";
import type {
  SendAadhaarOtpInput,
  VerifyAadhaarOtpInput,
  VerifyPanInput,
  VerifyBankAccountInput,
} from "./kyc.schema";
import { isPanNameMismatch } from "./kyc.schema";
import { kycProviderClient } from "./kyc_provider.client";
import {
  PAN_VERIFICATION_SCOPE,
  StampMitraError,
  stampMitraClient,
} from "../stampmitra/stampmitra.client";

export const KYC_DOCUMENT_MAX_BYTES = 10 * 1024 * 1024;

function piiSecret(): string {
  const secret = loadEnv().PII_ENCRYPTION_SECRET;
  if (!secret || secret.length < 32) {
    throw new Error(
      "PII_ENCRYPTION_SECRET is not configured or is too short (min 32 chars). " +
        "Set it in the Render dashboard env vars for moozhayilapp-prod.",
    );
  }
  return secret;
}

function panHmacSecret(): string {
  const secret = loadEnv().PAN_HMAC_SECRET;
  if (!secret || secret.length < 32) {
    throw new Error(
      "PAN_HMAC_SECRET is not configured or is too short (min 32 chars). " +
        "Set it in the Render dashboard env vars for moozhayilapp-prod.",
    );
  }
  return secret;
}

function hashKycOtp(userId: string, otp: string): string {
  return sha256(`${loadEnv().OTP_HASH_SECRET}:kyc:${userId}:${otp}`);
}

function generateKycOtp(): string {
  if (process.env.NODE_ENV === "test") {
    return process.env.TEST_KYC_AADHAAR_OTP ?? "654321";
  }

  return randomOtp();
}

function addHours(date: Date, hours: number): Date {
  return new Date(date.getTime() + hours * 60 * 60 * 1000);
}

function addSeconds(date: Date, seconds: number): Date {
  return new Date(date.getTime() + seconds * 1000);
}

async function ensureKycDocument(userId: string) {
  return prisma.kycDocument.upsert({
    where: { userId },
    create: { userId },
    update: {},
  });
}

async function countRejections(userId: string): Promise<number> {
  return prisma.auditLog.count({
    where: {
      entityType: "user",
      entityId: userId,
      action: "kyc_rejected",
    },
  });
}

function computeResubmissionAllowedAt(
  kycStatus: KycStatus,
  reviewedAt: Date | null,
): string | null {
  if (kycStatus !== "rejected" || !reviewedAt) {
    return null;
  }

  const allowedAt = addHours(reviewedAt, KYC_RESUBMISSION_COOLDOWN_HOURS);
  if (allowedAt <= new Date()) {
    return null;
  }

  return allowedAt.toISOString();
}

async function assertCanStartKyc(userId: string): Promise<void> {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { kycStatus: true, kycDocument: { select: { reviewedAt: true } } },
  });

  if (!user) {
    throw new AppError(404, "NOT_FOUND", "User does not exist");
  }

  if (user.kycStatus === "in_review") {
    throw new AppError(409, "CONFLICT", "KYC submission is already in review");
  }

  if (user.kycStatus === "basic_verified" || user.kycStatus === "enhanced_verified") {
    throw new AppError(409, "CONFLICT", "KYC is already verified");
  }

  if (user.kycStatus === "rejected") {
    const allowedAt = computeResubmissionAllowedAt(
      user.kycStatus,
      user.kycDocument?.reviewedAt ?? null,
    );
    if (allowedAt) {
      throw new AppError(403, "FORBIDDEN", "KYC resubmission is on cooldown", {
        resubmission_allowed_at: allowedAt,
      });
    }

    const rejections = await countRejections(userId);
    if (rejections >= KYC_MAX_REJECTIONS_BEFORE_ESCALATION) {
      throw new AppError(
        403,
        "FORBIDDEN",
        "Multiple KYC rejections require manual support review",
      );
    }
  }
}

async function markInProgress(userId: string): Promise<void> {
  await prisma.user.updateMany({
    where: {
      id: userId,
      kycStatus: { in: ["not_started", "rejected"] },
    },
    data: { kycStatus: "in_progress" },
  });
}

export function mapPanProviderError(error: StampMitraError): AppError {
  if (error.status === 400) {
    const field = /name/i.test(error.message) ? "name" : "pan";
    return new AppError(400, "BAD_REQUEST", error.message, {
      fields: { [field]: error.message },
    });
  }

  if (error.status === 401 || error.status === 402) {
    return new AppError(
      503,
      "PROVIDER_UNAVAILABLE",
      "Verification is temporarily unavailable.",
    );
  }

  if (error.status === 403) {
    return new AppError(
      403,
      "FORBIDDEN",
      `PAN verification needs the ${PAN_VERIFICATION_SCOPE} scope.`,
    );
  }

  if (error.status === 404) {
    return new AppError(404, "NOT_FOUND", "That PAN check could not be found.");
  }

  if (error.status === 429) {
    return new AppError(429, "RATE_LIMITED", "Please try again shortly.");
  }

  return new AppError(
    503,
    "PROVIDER_UNAVAILABLE",
    "We couldn't verify the PAN just now. Please try again.",
  );
}

export function mapBankProviderError(error: StampMitraError): AppError {
  if (error.status === 400) {
    const field = /ifsc/i.test(error.message) ? "ifsc" : "account";
    return new AppError(400, "BAD_REQUEST", error.message, {
      fields: { [field]: error.message },
    });
  }

  if (error.status === 401 || error.status === 402) {
    return new AppError(
      503,
      "PROVIDER_UNAVAILABLE",
      "Verification is temporarily unavailable.",
    );
  }

  if (error.status === 403) {
    return new AppError(
      403,
      "FORBIDDEN",
      `Bank account verification needs scope.`,
    );
  }

  if (error.status === 404) {
    return new AppError(404, "NOT_FOUND", "That bank check could not be found.");
  }

  if (error.status === 429) {
    return new AppError(429, "RATE_LIMITED", "Please try again shortly.");
  }

  return new AppError(
    503,
    "PROVIDER_UNAVAILABLE",
    "We couldn't verify the bank account just now. Please try again.",
  );
}

export class KycService {
  async getStatus(userId: string) {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      // Select only what the status needs. Loading the whole record breaks
      // this endpoint (and the app's Profile tab) whenever the database is
      // missing a newer audit column.
      select: {
        kycStatus: true,
        deletedAt: true,
        kycDocument: {
          select: {
            aadhaarVerified: true,
            panVerified: true,
            selfieVerified: true,
            submittedAt: true,
            reviewedAt: true,
            rejectionReason: true,
          },
        },
      },
    });

    if (!user || user.deletedAt) {
      throw new AppError(404, "NOT_FOUND", "User does not exist");
    }

    const doc = user.kycDocument;

    // PAN auto-approval removed: users need manual review or Aadhaar verification
    const kycStatus = user.kycStatus;

    return {
      kyc_status: kycStatus,
      aadhaar_verified: doc?.aadhaarVerified ?? false,
      pan_verified: doc?.panVerified ?? false,
      selfie_verified: doc?.selfieVerified ?? false,
      submitted_at: doc?.submittedAt?.toISOString() ?? null,
      rejection_reason: doc?.rejectionReason ?? null,
      resubmission_allowed_at: computeResubmissionAllowedAt(
        user.kycStatus,
        doc?.reviewedAt ?? null,
      ),
    };
  }

  async sendAadhaarOtp(userId: string, input: SendAadhaarOtpInput) {
    await assertCanStartKyc(userId);
    await markInProgress(userId);

    const providerResult = await kycProviderClient.sendAadhaarOtp(
      input.aadhaar_number,
    );
    const env = loadEnv();
    const now = new Date();
    const otp = generateKycOtp();

    const otpHash =
      env.KYC_PROVIDER_MODE === "mock"
        ? hashKycOtp(userId, otp)
        : sha256(`live:${providerResult.providerSessionId}`);

    const session = await prisma.kycAadhaarSession.create({
      data: {
        userId,
        aadhaarNumberEncrypted: encryptSensitive(
          input.aadhaar_number,
          piiSecret(),
        ),
        otpHash,
        expiresAt: addSeconds(now, KYC_AADHAAR_OTP_TTL_SECONDS),
      },
      select: { id: true },
    });

    return {
      session_id: session.id,
      expires_in_seconds: KYC_AADHAAR_OTP_TTL_SECONDS,
    };
  }

  async verifyAadhaarOtp(userId: string, input: VerifyAadhaarOtpInput) {
    const session = await prisma.kycAadhaarSession.findFirst({
      where: {
        id: input.session_id,
        userId,
        verifiedAt: null,
      },
    });

    if (!session || session.expiresAt <= new Date()) {
      throw new AppError(400, "BAD_REQUEST", "Aadhaar OTP session is invalid or expired");
    }

    if (session.attempts >= KYC_MAX_AADHAAR_OTP_ATTEMPTS) {
      throw new AppError(429, "RATE_LIMITED", "Too many Aadhaar OTP attempts");
    }

    const aadhaarNumber = decryptSensitive(
      session.aadhaarNumberEncrypted,
      piiSecret(),
    );
    const providerResult = await kycProviderClient.verifyAadhaarOtp(
      aadhaarNumber,
      input.otp,
    );

    const env = loadEnv();
    const verified =
      env.KYC_PROVIDER_MODE === "mock"
        ? providerResult.verified &&
          safeCompare(session.otpHash, hashKycOtp(userId, input.otp))
        : providerResult.verified;

    if (!verified) {
      await prisma.kycAadhaarSession.update({
        where: { id: session.id },
        data: { attempts: { increment: 1 } },
      });
      throw new AppError(400, "BAD_REQUEST", "Invalid Aadhaar OTP");
    }

    await prisma.$transaction(async (tx) => {
      await tx.kycAadhaarSession.update({
        where: { id: session.id },
        data: { verifiedAt: new Date() },
      });

      await tx.kycDocument.upsert({
        where: { userId },
        create: {
          userId,
          aadhaarNumberEncrypted: session.aadhaarNumberEncrypted,
          aadhaarVerified: true,
          nameOnAadhaarEncrypted: encryptSensitive(
            providerResult.nameOnAadhaar,
            piiSecret(),
          ),
        },
        update: {
          aadhaarNumberEncrypted: session.aadhaarNumberEncrypted,
          aadhaarVerified: true,
          nameOnAadhaarEncrypted: encryptSensitive(
            providerResult.nameOnAadhaar,
            piiSecret(),
          ),
        },
      });
    });

    return {
      verified: true,
      name_on_aadhaar_masked: maskName(providerResult.nameOnAadhaar),
    };
  }

  async verifyPan(userId: string, input: VerifyPanInput) {
    await assertCanStartKyc(userId);
    await markInProgress(userId);
    await checkPanRateLimit(userId);

    let providerResult;
    try {
      providerResult = await kycProviderClient.verifyPan(
        input.pan_number,
        input.name,
      );
    } catch (error) {
      if (error instanceof StampMitraError) {
        throw mapPanProviderError(error);
      }
      throw error;
    }

    // StampMitra's boolean `nameMatch` returned false for an exact name, so
    // compare against the registered name ourselves when we have it.
    if (input.name && providerResult.nameOnPan) {
      providerResult = {
        ...providerResult,
        nameMatchResult: namesMatch(input.name, providerResult.nameOnPan)
          ? "MATCH"
          : "NO_MATCH",
      };
    }

    const nameMismatch = isPanNameMismatch(
      input.name,
      providerResult.nameMatchResult,
      providerResult.nameOnPan,
    );
    const accepted = providerResult.verified && !nameMismatch;
    const checkedAt = new Date();

    // Enforce PAN uniqueness: check if another account already used this PAN
    const computedHmac = panHmac(input.pan_number, panHmacSecret());
    const existingPan = await prisma.kycDocument.findFirst({
      where: {
        panHmac: computedHmac,
        userId: { not: userId },
      },
      select: { userId: true },
    });

    if (existingPan) {
      throw new AppError(
        409,
        "CONFLICT",
        "This PAN is already associated with another account",
      );
    }

    const acceptedFields = accepted
      ? {
          panNumberEncrypted: encryptSensitive(input.pan_number, piiSecret()),
          panHmac: computedHmac,
          ...(providerResult.nameOnPan
            ? {
                nameOnPanEncrypted: encryptSensitive(
                  providerResult.nameOnPan,
                  piiSecret(),
                ),
              }
            : {}),
        }
      : {
          panVerified: false,
          panHmac: null,
        };

    const docData = {
      panReferenceId: providerResult.referenceId,
      panValid: providerResult.verified,
      panCheckedAt: checkedAt,
      panVerified: accepted,
      ...acceptedFields,
    };

    // PAN verification alone no longer grants enhanced_verified.
    // User remains in_progress and must complete additional verification
    // (Aadhaar, DigiLocker) or submit for manual admin review.
    await prisma.$transaction(async (tx) => {
      await tx.kycDocument.upsert({
        where: { userId },
        create: { userId, ...docData },
        update: docData,
      });
    });

    await writeAuditLog({
      actorType: "user",
      actorId: userId,
      action: "kyc_pan_checked",
      entityType: "user",
      entityId: userId,
      after: {
        reference_id: providerResult.referenceId,
        valid: providerResult.verified,
        name_mismatch: nameMismatch,
        checked_at: checkedAt.toISOString(),
      },
    });

    return {
      reference_id: providerResult.referenceId,
      valid: providerResult.verified,
      registered_name: providerResult.nameOnPan
        ? maskName(providerResult.nameOnPan)
        : null,
      pan_status: providerResult.panStatus,
      name_match_result: providerResult.nameMatchResult,
      message: providerResult.message,
      pan_masked: maskPan(input.pan_number),
      name_mismatch: nameMismatch,
      kyc_status: "in_progress",
    };
  }

  async verifyBankAccount(userId: string, input: VerifyBankAccountInput) {
    await assertCanStartKyc(userId);
    await markInProgress(userId);

    let providerResult;
    try {
      providerResult = await stampMitraClient.verifyBankAccount({
        accountNumber: input.account_number,
        ifsc: input.ifsc,
        name: input.name,
      });
    } catch (error) {
      if (error instanceof StampMitraError) {
        throw mapBankProviderError(error);
      }
      throw error;
    }

    const nameMismatch = input.name
      ? providerResult.nameMatchResult &&
        providerResult.nameMatchResult.toUpperCase() !== "MATCH" &&
        providerResult.nameMatchResult.toUpperCase() !== "GOOD_MATCH" &&
        providerResult.nameMatchResult.toUpperCase() !== "PARTIAL_MATCH"
      : false;

    await writeAuditLog({
      actorType: "user",
      actorId: userId,
      action: "kyc_bank_account_checked",
      entityType: "user",
      entityId: userId,
      after: {
        reference_id: providerResult.referenceId,
        verified: providerResult.verified,
        name_mismatch: nameMismatch,
        checked_at: new Date().toISOString(),
      },
    });

    return {
      verified: providerResult.verified,
      reference_id: providerResult.referenceId,
      account_status: providerResult.accountStatus,
      name_match_result: providerResult.nameMatchResult,
      name_at_bank_masked: providerResult.nameAtBankMasked,
      bank_name: providerResult.bankName,
      branch: providerResult.branch,
      account_masked: providerResult.accountMasked,
      message: providerResult.message,
      name_mismatch: nameMismatch,
    };
  }

  async uploadSelfie(
    userId: string,
    file: { buffer: Buffer; mimetype: string; size: number },
  ) {
    await assertCanStartKyc(userId);
    await markInProgress(userId);

    if (!["image/jpeg", "image/png"].includes(file.mimetype)) {
      throw new AppError(422, "UNPROCESSABLE", "Selfie must be JPEG or PNG");
    }

    if (file.size > KYC_SELFIE_MAX_BYTES) {
      throw new AppError(422, "UNPROCESSABLE", "Selfie exceeds 5MB limit");
    }

    const verification = await kycProviderClient.verifySelfie(
      file.buffer,
      file.mimetype,
    );
    if (!verification.faceDetected) {
      throw new AppError(
        422,
        "UNPROCESSABLE",
        "No face detected in selfie image",
      );
    }

    const stored = await storeKycSelfie(userId, file.buffer, file.mimetype);

    await prisma.kycDocument.upsert({
      where: { userId },
      create: {
        userId,
        selfieS3Key: stored.s3Key,
        selfieVerified: true,
      },
      update: {
        selfieS3Key: stored.s3Key,
        selfieVerified: true,
      },
    });

    return {
      uploaded: true,
      face_detected: true,
    };
  }

  async submit(userId: string) {
    const doc = await ensureKycDocument(userId);
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });

    if (!user) {
      throw new AppError(404, "NOT_FOUND", "User does not exist");
    }

    if (user.kycStatus === "in_review") {
      throw new AppError(409, "CONFLICT", "KYC is already submitted for review");
    }

    if (!doc.aadhaarVerified && !doc.panVerified) {
      throw new AppError(
        422,
        "UNPROCESSABLE",
        "PAN verification is required before submission",
      );
    }

    // PAN-only submissions cannot be approved (admin needs the nominee
    // document), and in_review blocks resubmission, so stop them here
    // instead of leaving the user stuck. Use /kyc/submit-with-nominee.
    if (!doc.aadhaarVerified && !doc.additionalDocumentS3Key) {
      throw new AppError(
        422,
        "UNPROCESSABLE",
        "Add nominee details and a supporting document to submit KYC",
      );
    }

    const now = new Date();

    await prisma.$transaction(async (tx) => {
      await tx.kycDocument.update({
        where: { userId },
        data: {
          submittedAt: now,
          rejectionReason: null,
          reviewedAt: null,
          reviewerId: null,
        },
      });

      await tx.user.update({
        where: { id: userId },
        data: { kycStatus: "in_review" },
      });
    });

    await writeAuditLog({
      actorType: "user",
      actorId: userId,
      action: "kyc_submitted",
      entityType: "user",
      entityId: userId,
      after: { kyc_status: "in_review" },
    });

    return {
      kyc_status: "in_review" as const,
      estimated_completion: `${KYC_ESTIMATED_REVIEW_MINUTES} minutes`,
    };
  }

  resolveVerifiedTier(doc: {
    aadhaarVerified: boolean;
    panVerified: boolean;
    selfieVerified: boolean;
    nameOnAadhaarEncrypted: string | null;
    nameOnPanEncrypted: string | null;
  }): KycStatus {
    const hasAadhaar = doc.aadhaarVerified;
    const hasPan = doc.panVerified;

    if (hasAadhaar && hasPan) {
      const aadhaarName = doc.nameOnAadhaarEncrypted
        ? decryptSensitive(doc.nameOnAadhaarEncrypted, piiSecret())
        : "";
      const panName = doc.nameOnPanEncrypted
        ? decryptSensitive(doc.nameOnPanEncrypted, piiSecret())
        : "";

      if (!namesMatch(aadhaarName, panName)) {
        throw new AppError(
          422,
          "UNPROCESSABLE",
          "Names on Aadhaar and PAN do not match",
        );
      }

      return "enhanced_verified";
    }

    // A verified PAN alone is not sufficient. The launch KYC path is PAN +
    // nominee + supporting document checked by an admin (see
    // AdminService.approveKyc); Aadhaar is optional and not required.
    if (hasPan && !hasAadhaar) {
      throw new AppError(
        422,
        "UNPROCESSABLE",
        "PAN verification alone is insufficient. Submit nominee details with a supporting document for review.",
      );
    }

    if (hasAadhaar) {
      return "basic_verified";
    }

    throw new AppError(
      422,
      "UNPROCESSABLE",
      "Insufficient verified documents for approval",
    );
  }

  /**
   * Store a nominee/supporting document sent through the API.
   * Returns the key the client passes to submitWithNominee.
   */
  async uploadDocument(userId: string, file: { buffer: Buffer; size: number }) {
    await assertCanStartKyc(userId);

    if (file.size > KYC_DOCUMENT_MAX_BYTES) {
      throw new AppError(422, "UNPROCESSABLE", "Document must be under 10MB");
    }

    const kind = detectKycDocumentKind(file.buffer);
    if (!kind) {
      throw new AppError(422, "UNPROCESSABLE", "Document must be a JPG, PNG, or PDF");
    }

    const stored = await storeKycDocument(userId, file.buffer, kind);
    return { s3_key: stored.s3Key };
  }

  /**
   * Submit KYC with nominee and additional document.
   * This sets status to in_review for manual admin approval.
   */
  async submitWithNominee(
    userId: string,
    input: {
      nominee_name: string;
      nominee_relationship: string;
      additional_document_s3_key: string;
      additional_document_type: string;
    },
  ) {
    const doc = await ensureKycDocument(userId);
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });

    if (!user) {
      throw new AppError(404, "NOT_FOUND", "User does not exist");
    }

    if (user.kycStatus === "in_review") {
      throw new AppError(409, "CONFLICT", "KYC is already submitted for review");
    }

    // Require PAN verification before submission
    if (!doc.panVerified) {
      throw new AppError(
        422,
        "UNPROCESSABLE",
        "PAN verification is required before submission",
      );
    }

    // The key must come from this user's presigned upload, not someone else's.
    if (!input.additional_document_s3_key.startsWith(`kyc-documents/${userId}/`)) {
      throw new AppError(400, "BAD_REQUEST", "Invalid document reference");
    }

    const now = new Date();

    await prisma.$transaction(async (tx) => {
      await tx.kycDocument.update({
        where: { userId },
        data: {
          nomineeName: input.nominee_name,
          nomineeRelationship: input.nominee_relationship,
          additionalDocumentS3Key: input.additional_document_s3_key,
          additionalDocumentType: input.additional_document_type,
          additionalDocumentVerified: false,
          submittedAt: now,
        },
      });

      await tx.user.update({
        where: { id: userId },
        data: { kycStatus: "in_review" },
      });
    });

    await writeAuditLog({
      actorType: "user",
      actorId: userId,
      action: "kyc_submitted_with_nominee",
      entityType: "user",
      entityId: userId,
      after: {
        submitted_at: now.toISOString(),
        nominee_name: input.nominee_name,
        nominee_relationship: input.nominee_relationship,
        document_type: input.additional_document_type,
      },
    });

    return {
      status: "in_review",
      message: "KYC submitted successfully for admin review",
    };
  }
}

export const kycService = new KycService();
