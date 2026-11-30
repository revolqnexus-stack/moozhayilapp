#!/usr/bin/env tsx
/**
 * Backfill pan_hmac for all KYC documents that have an encrypted PAN.
 * 
 * Run this BEFORE creating the unique index in the migration:
 *   npx tsx scripts/backfill-pan-hmac.ts
 * 
 * Then apply the unique index manually:
 *   psql $DATABASE_URL -c 'CREATE UNIQUE INDEX "uniq_kyc_documents_pan_hmac" ON "kyc_documents"("pan_hmac") WHERE "pan_hmac" IS NOT NULL;'
 */

import { prisma } from "../src/db/prisma";
import { loadEnv } from "../src/config/env";
import { decryptSensitive } from "../src/utils/crypto";
import { panHmac } from "../src/utils/crypto";

async function main() {
  const env = loadEnv();
  
  if (!env.PAN_HMAC_SECRET || env.PAN_HMAC_SECRET.length < 32) {
    throw new Error("PAN_HMAC_SECRET must be set and at least 32 characters");
  }

  if (!env.PII_ENCRYPTION_SECRET || env.PII_ENCRYPTION_SECRET.length < 32) {
    throw new Error("PII_ENCRYPTION_SECRET must be set to decrypt PANs");
  }

  console.log("[backfill-pan-hmac] Starting...");

  const docs = await prisma.kycDocument.findMany({
    where: {
      panNumberEncrypted: { not: null },
      panHmac: null,
    },
    select: {
      id: true,
      userId: true,
      panNumberEncrypted: true,
    },
  });

  console.log(`[backfill-pan-hmac] Found ${docs.length} documents to backfill`);

  let updated = 0;
  let errors = 0;
  const duplicates: Array<{ pan: string; userIds: string[] }> = [];

  for (const doc of docs) {
    if (!doc.panNumberEncrypted) continue;

    try {
      const pan = decryptSensitive(doc.panNumberEncrypted, env.PII_ENCRYPTION_SECRET);
      const hmac = panHmac(pan, env.PAN_HMAC_SECRET);

      // Check for existing HMAC (another account already verified this PAN)
      const existing = await prisma.kycDocument.findFirst({
        where: { panHmac: hmac },
        select: { userId: true },
      });

      if (existing) {
        duplicates.push({
          pan: pan.slice(0, 2) + "***" + pan.slice(-2), // mask for logs
          userIds: [existing.userId, doc.userId],
        });
        console.warn(
          `[backfill-pan-hmac] WARNING: Duplicate PAN detected for users ${existing.userId} and ${doc.userId}`
        );
        // Don't update this record; leave pan_hmac NULL so the unique constraint won't reject it
        continue;
      }

      await prisma.kycDocument.update({
        where: { id: doc.id },
        data: { panHmac: hmac },
      });

      updated++;
    } catch (error) {
      errors++;
      console.error(
        `[backfill-pan-hmac] Error processing document ${doc.id}:`,
        error instanceof Error ? error.message : error
      );
    }
  }

  console.log(`[backfill-pan-hmac] Done. Updated: ${updated}, Errors: ${errors}`);

  if (duplicates.length > 0) {
    console.log("\n[backfill-pan-hmac] DUPLICATES FOUND:");
    console.log(
      "The following PANs are associated with multiple accounts. " +
        "Review these manually before applying the unique constraint:"
    );
    console.table(duplicates);
    console.log(
      "\nAction required: decide which accounts to keep verified, then run the index creation:\n" +
        '  psql $DATABASE_URL -c \'CREATE UNIQUE INDEX "uniq_kyc_documents_pan_hmac" ON "kyc_documents"("pan_hmac") WHERE "pan_hmac" IS NOT NULL;\''
    );
  } else {
    console.log(
      "\nNo duplicates found. Safe to apply the unique constraint:\n" +
        '  psql $DATABASE_URL -c \'CREATE UNIQUE INDEX "uniq_kyc_documents_pan_hmac" ON "kyc_documents"("pan_hmac") WHERE "pan_hmac" IS NOT NULL;\''
    );
  }

  await prisma.$disconnect();
}

main().catch((error) => {
  console.error("[backfill-pan-hmac] Fatal error:", error);
  process.exit(1);
});
