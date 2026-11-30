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

describe("KYC PAN Concurrent Requests (Database Uniqueness)", () => {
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

  it("rejects concurrent duplicate PAN submissions", async () => {
    // Clean up any previous state
    await cleanupKyc();

    const { accessToken: token1 } = await signIn(app, "+919000000101");
    const { accessToken: token2 } = await signIn(app, "+919000000102");

    // Fire both requests at the same time
    const [result1, result2] = await Promise.allSettled([
      request(app)
        .post("/v1/kyc/pan/verify")
        .set("Authorization", `Bearer ${token1}`)
        .send({ pan_number: "TESTC1234A", name: "MOCK KYC USER" }),
      request(app)
        .post("/v1/kyc/pan/verify")
        .set("Authorization", `Bearer ${token2}`)
        .send({ pan_number: "TESTC1234A", name: "MOCK KYC USER" }),
    ]);

    // Exactly one should succeed
    const statuses = [
      result1.status === "fulfilled" ? result1.value.status : null,
      result2.status === "fulfilled" ? result2.value.status : null,
    ];

    const successes = statuses.filter((s) => s === 200).length;
    const conflicts = statuses.filter((s) => s === 409).length;

    expect(successes).toBe(1);
    expect(conflicts).toBe(1);

    // Verify only one record was created
    const docs = await prisma.kycDocument.findMany({
      where: {
        panHmac: { not: null },
      },
      select: { panHmac: true },
    });

    const hmacCounts = docs.reduce((acc, doc) => {
      if (doc.panHmac) {
        acc[doc.panHmac] = (acc[doc.panHmac] || 0) + 1;
      }
      return acc;
    }, {} as Record<string, number>);

    // No HMAC should appear more than once
    Object.values(hmacCounts).forEach((count) => {
      expect(count).toBe(1);
    });
  });
});
