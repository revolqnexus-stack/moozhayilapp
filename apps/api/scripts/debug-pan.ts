/**
 * Reproduces POST /v1/kyc/pan/verify for one user and prints the real error.
 * Database writes run inside a transaction that is ALWAYS rolled back, so
 * production data is not changed. One paid StampMitra check is made.
 *
 *   cd apps/api
 *   DATABASE_URL='<prod url>' node --import tsx scripts/debug-pan.ts <phone> <PAN> ["NAME"]
 *
 * Other settings come from PRODUCTION_ENV_RENDER.txt (gitignored). A
 * DATABASE_URL set on the command line wins over the file.
 */
import fs from "node:fs";
import path from "node:path";

function loadEnvFile(file: string): void {
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const match = line.match(/^\s*([A-Z_][A-Z0-9_]*)=(.*)$/);
    if (!match) continue;
    const key = match[1] as string;
    if (process.env[key]) continue;
    process.env[key] = (match[2] as string).trim().replace(/^['"]|['"]$/g, "").trim();
  }
}

class Rollback extends Error {}

function printError(step: string, error: unknown): void {
  const err = error as Record<string, unknown> & Error;
  console.log(`\nFAILED at step: ${step}`);
  console.log("name:   ", err?.name);
  console.log("message:", err?.message);
  for (const key of ["code", "statusCode", "status", "meta", "details"]) {
    if (err?.[key] !== undefined) console.log(`${key}:`, JSON.stringify(err[key]));
  }
  console.log("\nstack:\n", err?.stack);
}

async function main(): Promise<void> {
  const [phone, panArg, name] = process.argv.slice(2);
  if (!phone || !panArg) {
    console.log('Usage: DATABASE_URL=... node --import tsx scripts/debug-pan.ts <phone> <PAN> ["NAME"]');
    process.exit(1);
  }
  const pan = panArg.toUpperCase();

  loadEnvFile(path.join(__dirname, "../../../PRODUCTION_ENV_RENDER.txt"));
  console.log("DB:", (process.env.DATABASE_URL ?? "").replace(/^.*@/, "").replace(/\?.*$/, ""));

  const { prisma } = await import("../src/db/prisma");
  const { encryptSensitive } = await import("../src/utils/crypto");
  const { maskName, maskPan } = await import("../src/utils/pii");
  const { isPanNameMismatch } = await import("../src/modules/kyc/kyc.schema");
  const { stampMitraClient } = await import("../src/modules/stampmitra/stampmitra.client");
  const { loadEnv } = await import("../src/config/env");
  const { namesMatch } = await import("../src/utils/name_match");

  try {
    const total = await prisma.user.count();
    const last6 = phone.replace(/\D/g, "").slice(-6);
    const user = await prisma.user.findFirst({
      where: { phone: { contains: last6 } },
      select: {
        id: true,
        phone: true,
        kycStatus: true,
        deletedAt: true,
        kycDocument: true,
      },
    });
    console.log(`Users in DB: ${total}`);
    if (!user) {
      console.log(`No user with phone containing ${last6}`);
      return;
    }
    console.log("User:", user.id, user.phone, "kycStatus:", user.kycStatus);
    console.log(
      "Existing kyc_documents row:",
      user.kycDocument
        ? JSON.stringify({
            panVerified: user.kycDocument.panVerified,
            selfieVerified: user.kycDocument.selfieVerified,
            submittedAt: user.kycDocument.submittedAt,
          })
        : "none",
    );

    let step = "loadEnv";
    let secret: string;
    try {
      const env = loadEnv();
      secret = env.PII_ENCRYPTION_SECRET ?? "";
      console.log("Env OK. KYC_PROVIDER_MODE:", env.KYC_PROVIDER_MODE);
    } catch (e) {
      printError(step, e);
      return;
    }

    step = "StampMitra verifyPan";
    let result;
    try {
      result = await stampMitraClient.verifyPan({ pan, ...(name ? { name } : {}) });
      console.log("StampMitra OK:", JSON.stringify({ ...result, registeredName: result.registeredName ? maskName(result.registeredName) : null }));
    } catch (e) {
      printError(step, e);
      return;
    }

    if (name && result.registeredName) {
      result = {
        ...result,
        nameMatchResult: namesMatch(name, result.registeredName) ? "MATCH" : "NO_MATCH",
      };
    }
    const nameMismatch = isPanNameMismatch(name, result.nameMatchResult);
    const accepted = result.valid && !nameMismatch;
    console.log("accepted:", accepted, "nameMismatch:", nameMismatch);

    step = "encrypt";
    let acceptedFields: Record<string, unknown>;
    try {
      acceptedFields = accepted
        ? {
            panNumberEncrypted: encryptSensitive(pan, secret),
            ...(result.registeredName
              ? { nameOnPanEncrypted: encryptSensitive(result.registeredName, secret) }
              : {}),
          }
        : { panVerified: false };
    } catch (e) {
      printError(step, e);
      return;
    }

    const checkedAt = new Date();
    const r = result;
    try {
      await prisma.$transaction(async (tx) => {
        step = "kycDocument.upsert";
        await tx.kycDocument.upsert({
          where: { userId: user.id },
          create: {
            userId: user.id,
            panReferenceId: r.referenceId,
            panValid: r.valid,
            panCheckedAt: checkedAt,
            panVerified: accepted,
            ...acceptedFields,
          },
          update: {
            panReferenceId: r.referenceId,
            panValid: r.valid,
            panCheckedAt: checkedAt,
            panVerified: accepted,
            ...acceptedFields,
          },
        });
        console.log("upsert OK");

        step = "user.update kycStatus=basic_verified";
        await tx.user.update({
          where: { id: user.id },
          data: { kycStatus: "basic_verified", kycVerifiedAt: checkedAt },
        });
        console.log("mark verified OK");

        step = "auditLog.create";
        await tx.auditLog.create({
          data: {
            actorType: "user",
            actorId: user.id,
            action: "kyc_pan_checked",
            entityType: "user",
            entityId: user.id,
            after: {
              reference_id: r.referenceId,
              valid: r.valid,
              name_mismatch: nameMismatch,
              checked_at: checkedAt.toISOString(),
            },
          },
        });
        console.log("audit log OK");

        step = "build response";
        maskPan(pan);
        if (r.registeredName) maskName(r.registeredName);
        console.log("response OK");

        throw new Rollback("rollback");
      });
    } catch (e) {
      if (e instanceof Rollback) {
        console.log("\nALL STEPS PASSED (database changes rolled back).");
        return;
      }
      printError(step, e);
    }
  } finally {
    await prisma.$disconnect();
  }
}

void main();
