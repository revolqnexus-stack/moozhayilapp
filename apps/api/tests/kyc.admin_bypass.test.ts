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
import {
  signAdminStepUpToken,
  signAdminToken,
} from "../src/modules/admin/admin.middleware";
import type { AdminRole } from "@prisma/client";
import { loadEnv } from "../src/config/env";
import { encryptSensitive } from "../src/utils/crypto";

async function cleanupKyc() {
  await prisma.auditLog.deleteMany();
  await prisma.kycDocument.deleteMany();
  await prisma.adminUser.deleteMany();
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

// Several tests seed the same reviewer and the DB is cleaned once per file,
// so reuse the row instead of tripping the unique email constraint.
async function seedAdmin() {
  return prisma.adminUser.upsert({
    where: { email: "kyc.reviewer@moozhayil.com" },
    update: {},
    create: {
      email: "kyc.reviewer@moozhayil.com",
      name: "KYC Reviewer",
      role: "kyc_reviewer",
    },
  });
}

function adminAuthHeaders(adminId: string, role: AdminRole) {
  return {
    Authorization: `Bearer ${signAdminToken(adminId, role)}`,
    "x-admin-step-up": signAdminStepUpToken(adminId),
  };
}

describe("KYC Admin Approval Bypass Prevention", () => {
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

  it("admin cannot approve PAN-only account", async () => {
    const admin = await seedAdmin();
    const { userId } = await signIn(app, "+919000000201");

    // User verifies PAN only (no Aadhaar)
    await prisma.kycDocument.create({
      data: {
        userId,
        panVerified: true,
        aadhaarVerified: false,
      },
    });

    // User submits for review
    await prisma.user.update({
      where: { id: userId },
      data: { kycStatus: "in_review" },
    });

    await prisma.kycDocument.update({
      where: { userId },
      data: { submittedAt: new Date() },
    });

    // Admin tries to approve
    const response = await request(app)
      .post(`/v1/admin/kyc/${userId}/approve`)
      .set(adminAuthHeaders(admin.id, "kyc_reviewer"))
      .expect(422);

    expect(response.body.error.message).toMatch(/nominee/i);
    // Aadhaar is no longer part of the required KYC path.
    expect(response.body.error.message).not.toMatch(/Aadhaar/i);

    // User should still be in_review
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });

    expect(user?.kycStatus).toBe("in_review");
  });

  it("admin can approve when both PAN and Aadhaar are verified", async () => {
    const admin = await seedAdmin();
    const { userId } = await signIn(app, "+919000000202");

    // User has both PAN and Aadhaar verified
    await prisma.kycDocument.create({
      data: {
        userId,
        panVerified: true,
        aadhaarVerified: true,
        nameOnPanEncrypted: encryptSensitive(
          "Mock KYC User",
          loadEnv().PII_ENCRYPTION_SECRET,
        ),
        nameOnAadhaarEncrypted: encryptSensitive(
          "Mock KYC User",
          loadEnv().PII_ENCRYPTION_SECRET,
        ),
      },
    });

    await prisma.user.update({
      where: { id: userId },
      data: { kycStatus: "in_review" },
    });

    await prisma.kycDocument.update({
      where: { userId },
      data: { submittedAt: new Date() },
    });

    // Admin approves
    const response = await request(app)
      .post(`/v1/admin/kyc/${userId}/approve`)
      .set(adminAuthHeaders(admin.id, "kyc_reviewer"))
      .expect(200);

    expect(response.body.kyc_status).toBe("enhanced_verified");

    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });

    expect(user?.kycStatus).toBe("enhanced_verified");
  });

  async function seedPanWithDocument(phone: string) {
    const { userId } = await signIn(app, phone);
    await prisma.kycDocument.create({
      data: {
        userId,
        panVerified: true,
        aadhaarVerified: false,
        nomineeName: "Asha",
        nomineeRelationship: "Sibling",
        additionalDocumentS3Key: `kyc-documents/${userId}/doc.jpg`,
        additionalDocumentType: "identity_proof",
        submittedAt: new Date(),
      },
    });
    await prisma.user.update({
      where: { id: userId },
      data: { kycStatus: "in_review" },
    });
    return userId;
  }

  it("lists nominee and document for review", async () => {
    const admin = await seedAdmin();
    const userId = await seedPanWithDocument("+919000000203");

    const response = await request(app)
      .get("/v1/admin/kyc/reviews")
      .set(adminAuthHeaders(admin.id, "kyc_reviewer"))
      .expect(200);

    const review = response.body.reviews.find(
      (item: { user_id: string }) => item.user_id === userId,
    );
    expect(review).toMatchObject({
      nominee_name: "Asha",
      nominee_relationship: "Sibling",
      additional_document_type: "identity_proof",
      additional_document_verified: false,
    });
  });

  it("requires the reviewer to confirm the document before approving PAN + document", async () => {
    const admin = await seedAdmin();
    const userId = await seedPanWithDocument("+919000000204");

    const response = await request(app)
      .post(`/v1/admin/kyc/${userId}/approve`)
      .set(adminAuthHeaders(admin.id, "kyc_reviewer"))
      .send({})
      .expect(422);

    expect(response.body.error.message).toMatch(/uploaded document/i);
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });
    expect(user?.kycStatus).toBe("in_review");
  });

  it("approves PAN + reviewer-verified document as basic_verified", async () => {
    const admin = await seedAdmin();
    const userId = await seedPanWithDocument("+919000000205");

    const response = await request(app)
      .post(`/v1/admin/kyc/${userId}/approve`)
      .set(adminAuthHeaders(admin.id, "kyc_reviewer"))
      .send({ document_verified: true })
      .expect(200);

    expect(response.body.kyc_status).toBe("basic_verified");
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: { kycDocument: true },
    });
    expect(user?.kycStatus).toBe("basic_verified");
    expect(user?.kycDocument?.additionalDocumentVerified).toBe(true);
    expect(user?.kycDocument?.reviewerId).toBe(admin.id);
  });
});
