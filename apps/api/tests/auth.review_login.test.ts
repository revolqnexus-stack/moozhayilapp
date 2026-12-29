/**
 * Store-review login (REVIEW_PHONE / REVIEW_OTP), with Prisma and SMS mocked
 * (no DB needed).
 */
process.env.DATABASE_URL ??= "postgresql://postgres:postgres@localhost:5432/moozhayil";
process.env.REDIS_URL ??= "redis://localhost:6379";
process.env.NODE_ENV ??= "test";

// .env.test leaves optional provider vars as "", which the env schema rejects.
for (const [key, value] of Object.entries(process.env)) {
  if (value === "") delete process.env[key];
}

const prismaMock = {
  user: { findUnique: jest.fn() },
  otpSession: { create: jest.fn(), delete: jest.fn() },
};

jest.mock("../src/db/prisma", () => ({ prisma: prismaMock }));

const sendOtpSms = jest.fn();
jest.mock("../src/modules/auth/sms.client", () => ({
  sendOtpSms: (...args: unknown[]) => sendOtpSms(...args),
}));

import { loadEnv } from "../src/config/env";
import { authService, reviewOtpFor } from "../src/modules/auth/auth.service";
import { sha256 } from "../src/utils/crypto";

const REVIEW_PHONE = "+919000012345";
const REVIEW_OTP = "246810";

function expectedHash(phone: string, otp: string): string {
  return sha256(`${loadEnv().OTP_HASH_SECRET}:${phone}:${otp}`);
}

describe("Store-review OTP login", () => {
  const saved = {
    phone: process.env.REVIEW_PHONE,
    otp: process.env.REVIEW_OTP,
    testOtp: process.env.TEST_OTP_CODE,
  };

  beforeEach(() => {
    process.env.REVIEW_PHONE = REVIEW_PHONE;
    process.env.REVIEW_OTP = REVIEW_OTP;
    process.env.TEST_OTP_CODE = "123456";
    prismaMock.user.findUnique.mockResolvedValue(null);
    prismaMock.otpSession.create.mockResolvedValue({ id: "otp-1" });
    sendOtpSms.mockResolvedValue(undefined);
  });

  afterAll(() => {
    for (const [key, value] of [
      ["REVIEW_PHONE", saved.phone],
      ["REVIEW_OTP", saved.otp],
      ["TEST_OTP_CODE", saved.testOtp],
    ] as const) {
      if (value === undefined) delete process.env[key];
      else process.env[key] = value;
    }
  });

  it("uses REVIEW_OTP and skips SMS for the review phone", async () => {
    const result = await authService.sendOtp({ phone: REVIEW_PHONE });

    expect(result.otp_session_id).toBe("otp-1");
    expect(sendOtpSms).not.toHaveBeenCalled();
    const data = prismaMock.otpSession.create.mock.calls[0][0].data;
    expect(data.otpHash).toBe(expectedHash(REVIEW_PHONE, REVIEW_OTP));
  });

  it("matches the review phone after normalisation", () => {
    process.env.REVIEW_PHONE = "90000 12345";
    expect(reviewOtpFor(REVIEW_PHONE)).toBe(REVIEW_OTP);
  });

  it("sends SMS with the normal code for other phones", async () => {
    await authService.sendOtp({ phone: "+919876543210" });

    expect(sendOtpSms).toHaveBeenCalledWith({ phone: "+919876543210", otp: "123456" });
    const data = prismaMock.otpSession.create.mock.calls[0][0].data;
    expect(data.otpHash).toBe(expectedHash("+919876543210", "123456"));
  });

  it("is off unless both vars are set", async () => {
    delete process.env.REVIEW_OTP;
    expect(reviewOtpFor(REVIEW_PHONE)).toBeNull();

    await authService.sendOtp({ phone: REVIEW_PHONE });
    expect(sendOtpSms).toHaveBeenCalledTimes(1);

    process.env.REVIEW_OTP = "";
    expect(reviewOtpFor(REVIEW_PHONE)).toBeNull();
  });

  it("rejects a REVIEW_OTP that is not 6 digits", () => {
    process.env.REVIEW_OTP = "12ab";
    expect(() => loadEnv()).toThrow(/REVIEW_OTP/);
  });
});
