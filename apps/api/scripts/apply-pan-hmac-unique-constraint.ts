#!/usr/bin/env tsx
/**
 * Apply the partial unique constraint on pan_hmac after backfill is complete.
 * 
 * Run this AFTER backfill-pan-hmac.ts and duplicate resolution:
 *   npx tsx scripts/apply-pan-hmac-unique-constraint.ts
 * 
 * This creates a partial unique index that allows multiple NULL values
 * but enforces uniqueness on non-NULL pan_hmac values.
 */

import { prisma } from "../src/db/prisma";

async function main() {
  console.log("[apply-pan-hmac-unique-constraint] Checking current state...");

  // Check if the unique constraint already exists
  const existingIndex = await prisma.$queryRaw<Array<{ indexname: string }>>`
    SELECT indexname
    FROM pg_indexes
    WHERE tablename = 'kyc_documents'
      AND indexname = 'uniq_kyc_documents_pan_hmac';
  `;

  if (existingIndex.length > 0) {
    console.log(
      "[apply-pan-hmac-unique-constraint] Unique constraint already exists. Nothing to do."
    );
    await prisma.$disconnect();
    return;
  }

  // Check for any remaining NULL values that should have been backfilled
  const nullCount = await prisma.kycDocument.count({
    where: {
      panNumberEncrypted: { not: null },
      panHmac: null,
    },
  });

  if (nullCount > 0) {
    console.error(
      `[apply-pan-hmac-unique-constraint] ERROR: ${nullCount} records have panNumberEncrypted but NULL pan_hmac.`
    );
    console.error("Run the backfill script first: npx tsx scripts/backfill-pan-hmac.ts");
    await prisma.$disconnect();
    process.exit(1);
  }

  // Check for duplicates before applying the constraint
  const duplicates = await prisma.$queryRaw<
    Array<{ pan_hmac: string; count: bigint }>
  >`
    SELECT pan_hmac, COUNT(*) as count
    FROM kyc_documents
    WHERE pan_hmac IS NOT NULL
    GROUP BY pan_hmac
    HAVING COUNT(*) > 1;
  `;

  if (duplicates.length > 0) {
    console.error(
      `[apply-pan-hmac-unique-constraint] ERROR: ${duplicates.length} duplicate pan_hmac values found:`
    );
    console.table(duplicates);
    console.error(
      "Resolve duplicates manually before applying the unique constraint."
    );
    await prisma.$disconnect();
    process.exit(1);
  }

  console.log("[apply-pan-hmac-unique-constraint] Pre-checks passed. Applying unique constraint...");

  try {
    // Create the partial unique index
    // Partial index (WHERE pan_hmac IS NOT NULL) allows multiple NULL values
    // but enforces uniqueness on non-NULL values
    await prisma.$executeRawUnsafe(`
      CREATE UNIQUE INDEX "uniq_kyc_documents_pan_hmac"
      ON "kyc_documents"("pan_hmac")
      WHERE "pan_hmac" IS NOT NULL;
    `);

    console.log("[apply-pan-hmac-unique-constraint] ✅ Unique constraint successfully applied");
    console.log(
      "\nVerify with:\n" +
        "  psql $DATABASE_URL -c \"\\d kyc_documents\""
    );
  } catch (error) {
    console.error("[apply-pan-hmac-unique-constraint] Failed to apply constraint:", error);
    await prisma.$disconnect();
    process.exit(1);
  }

  await prisma.$disconnect();
}

main().catch((error) => {
  console.error("[apply-pan-hmac-unique-constraint] Fatal error:", error);
  process.exit(1);
});
