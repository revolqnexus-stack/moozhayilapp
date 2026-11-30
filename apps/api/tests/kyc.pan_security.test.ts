import request from "supertest";
import dotenv from "dotenv";

dotenv.config({ path: ".env.test" });

function stripEmptyEnv(keys: string[]) {
  for (const key of keys) {
    if (process.env[key] === "") {
      delete process.env[key];
    }
  }
}

stripEmptyEnv([
  "KYC_PROVIDER_BASE_URL",
  "KYC_PROVIDER_API_KEY",
  "S3_ENDPOINT",
  "S3_BUCKET",
  "S3_ACCESS_KEY_ID",
  "S3_SECRET_ACCESS_KEY",
  "S3_PUBLIC_BASE_URL",
  "MSG91_AUTH_KEY",
  "CASHFREE_APP_ID",
  "CASHFREE_SECRET_KEY",
  "FIREBASE_PROJECT_ID",
  "FIREBASE_CLIENT_EMAIL",
  "FIREBASE_PRIVATE_KEY",
  "SENTRY_DSN",
]);

import { createApp } from "../src/app";
import { prisma } from "../src/db/prisma";
import { verifyPanSchema, isPanNameMismatch } from "../src/modules/kyc/kyc.schema";
import { panHmac } from "../src/utils/crypto";
import { loadEnv } from "../src/config/env";

async function cleanupKyc() {
  await prisma.auditLog.deleteMany();
  await prisma.kycDocument.deleteMany();
  await prisma.authSession.deleteMany();
  await prisma.otpSession.deleteMany();
  await prisma.userIntent.deleteMany();
  await prisma.userDevice.deleteMany();
  await prisma.user.deleteMany();
}

async function signIn(app: ReturnType<typeof createApp>, phone: string) {
  const sendResponse = await request(app)
    .post("/v1/auth/send-otp")
    .send({ phone });

  const verifyResponse = await request(app)
    .post("/v1/auth/verify-otp")
    .send({
      otp_session_id: sendResponse.body.otp_session_id,
      otp: "123456",
    });

  return {
    accessToken: verifyResponse.body.access_token as string,
    userId: verifyResponse.body.user.id as string,
  };
}

describe("KYC PAN Security (Phase 1-3)", () => {
  let app: ReturnType<typeof createApp>;

  beforeAll(() => {
    process.env.NODE_ENV = "test";
    process.env.TEST_OTP_CODE = "123456";
    process.env.SMS_PROVIDER_MODE = "mock";
    process.env.KYC_PROVIDER_MODE = "mock";
    process.env.KYC_PAN_MAINTENANCE = "false";
    app = createApp();
  });

  beforeAll(async () => {
    await cleanupKyc();
  });

  afterAll(async () => {
    await cleanupKyc();
    await prisma.$disconnect();
  });

  describe("Phase 1: Name is required, fail closed", () => {
    it("rejects PAN verification without a name in the schema", () => {
      expect(() =>
        verifyPanSchema.parse({ pan_number: "ABCDE1234F" })
      ).toThrow();
    });

    it("rejects an empty name", () => {
      expect(() =>
        verifyPanSchema.parse({ pan_number: "ABCDE1234F", name: "" })
      ).toThrow(/name.*required/i);
    });

    it("requires name to be at least 2 characters", () => {
      expect(() =>
        verifyPanSchema.parse({ pan_number: "ABCDE1234F", name: "A" })
      ).toThrow(/at least 2 characters/i);
    });

    it("accepts a valid name", () => {
      const parsed = verifyPanSchema.parse({
        pan_number: "ABCDE1234F",
        name: "Rahul Kumar",
      });
      expect(parsed.name).toBe("Rahul Kumar");
    });

    it("fails closed when provider does not return registered name", () => {
      const mismatch = isPanNameMismatch("Rahul Kumar", "MATCH", null);
      expect(mismatch).toBe(true);
    });

    it("fails closed when provider does not return name match result", () => {
      const mismatch = isPanNameMismatch("Rahul Kumar", null, "RAHUL KUMAR");
      expect(mismatch).toBe(true);
    });

    it("accepts when both name and match result are present and match", () => {
      const mismatch = isPanNameMismatch("Rahul Kumar", "MATCH", "RAHUL KUMAR");
      expect(mismatch).toBe(false);
    });
  });

  describe("Phase 2: PAN HMAC uniqueness", () => {
    it("computes consistent HMACs for the same PAN", () => {
      const env = loadEnv();
      const hmac1 = panHmac("ABCDE1234F", env.PAN_HMAC_SECRET);
      const hmac2 = panHmac("abcde1234f", env.PAN_HMAC_SECRET);
      expect(hmac1).toBe(hmac2);
    });

    it("computes different HMACs for different PANs", () => {
      const env = loadEnv();
      const hmac1 = panHmac("ABCDE1234F", env.PAN_HMAC_SECRET);
      const hmac2 = panHmac("XYZAB5678C", env.PAN_HMAC_SECRET);
      expect(hmac1).not.toBe(hmac2);
    });

    it("rejects duplicate PAN verification across accounts", async () => {
      const { accessToken: token1 } = await signIn(app, "+919000000001");
      const { accessToken: token2 } = await signIn(app, "+919000000002");

      // First user verifies PAN
      const firstResponse = await request(app)
        .post("/v1/kyc/pan/verify")
        .set("Authorization", `Bearer ${token1}`)
        .send({ pan_number: "TESTM1234A", name: "MOCK KYC USER" });

      expect(firstResponse.status).toBe(200);

      // Second user tries to verify the same PAN
      const response = await request(app)
        .post("/v1/kyc/pan/verify")
        .set("Authorization", `Bearer ${token2}`)
        .send({ pan_number: "TESTM1234A", name: "MOCK KYC USER" })
        .expect(409);

      expect(response.body.error.code).toBe("CONFLICT");
      expect(response.body.error.message).toMatch(/already associated with another account/i);
    });
  });

  describe("Phase 3: No PAN-only auto-approval", () => {
    it("does not auto-approve after successful PAN verification", async () => {
      const { accessToken, userId } = await signIn(app, "+919000000003");

      const panResponse = await request(app)
        .post("/v1/kyc/pan/verify")
        .set("Authorization", `Bearer ${accessToken}`)
        .send({ pan_number: "TESTX5678B", name: "MOCK KYC USER" })
        .expect(200);

      expect(panResponse.body.kyc_status).toBe("in_progress");

      const statusResponse = await request(app)
        .get("/v1/kyc/status")
        .set("Authorization", `Bearer ${accessToken}`)
        .expect(200);

      expect(statusResponse.body.kyc_status).toBe("in_progress");
      expect(statusResponse.body.pan_verified).toBe(true);

      // Check user record
      const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { kycStatus: true },
      });
      expect(user?.kycStatus).toBe("in_progress");
    });

    it("does not backfill auto-approval in getStatus", async () => {
      const { accessToken, userId } = await signIn(app, "+919000000004");

      // Directly mark panVerified (simulating old behavior)
      await prisma.kycDocument.create({
        data: {
          userId,
          panVerified: true,
        },
      });

      await prisma.user.update({
        where: { id: userId },
        data: { kycStatus: "in_progress" },
      });

      // Call getStatus — it should NOT promote to enhanced_verified
      const statusResponse = await request(app)
        .get("/v1/kyc/status")
        .set("Authorization", `Bearer ${accessToken}`)
        .expect(200);

      expect(statusResponse.body.kyc_status).toBe("in_progress");

      // Confirm user is still in_progress
      const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { kycStatus: true },
      });
      expect(user?.kycStatus).toBe("in_progress");
    });

    it("requires Aadhaar for resolveVerifiedTier to approve", async () => {
      const { userId } = await signIn(app, "+919000000005");

      // User with PAN but no Aadhaar
      await prisma.kycDocument.create({
        data: {
          userId,
          panVerified: true,
          aadhaarVerified: false,
        },
      });

      // Admin tries to approve (which calls resolveVerifiedTier)
      const kycService = await import("../src/modules/kyc/kyc.service");
      const doc = await prisma.kycDocument.findUnique({
        where: { userId },
        select: {
          aadhaarVerified: true,
          panVerified: true,
          selfieVerified: true,
          nameOnAadhaarEncrypted: true,
          nameOnPanEncrypted: true,
        },
      });

      expect(() => {
        kycService.kycService.resolveVerifiedTier(doc!);
      }).toThrow(/PAN verification alone is insufficient/i);
    });
  });
});
