#!/usr/bin/env tsx
/**
 * Audit users who were auto-approved via PAN-only verification.
 * 
 * ⚠️  SECURITY WARNING: This script outputs sensitive PII including phone numbers,
 * names, and financial activity. The output CSV file must be:
 * - Generated in a secure environment only
 * - Never committed to Git
 * - Never uploaded to public storage
 * - Securely deleted after review
 * - Access-restricted during review
 * 
 * Generates a CSV of accounts approved through 'pan_auto' or 'pan_backfill',
 * showing their current KYC status, contributions, orders, and gold balance.
 * 
 * Usage:
 *   npx tsx scripts/audit-pan-auto-approved.ts > pan-auto-approved-accounts.csv
 * 
 * Note: Phone numbers and names are included for manual review. 
 * Raw PAN and Aadhaar numbers are NOT included (they remain encrypted).
 */

import { prisma } from "../src/db/prisma";

async function main() {
  console.log("[audit-pan-auto-approved] Finding affected accounts...");

  // Find users approved via PAN-only methods
  const auditLogs = await prisma.auditLog.findMany({
    where: {
      action: "kyc_approved",
      after: {
        path: ["method"],
        string_contains: "pan",
      },
    },
    select: {
      entityId: true,
      after: true,
      createdAt: true,
    },
    orderBy: { createdAt: "desc" },
  });

  const affectedUserIds = new Set(
    auditLogs
      .filter((log) => {
        const method = (log.after as any)?.method;
        return method === "pan_auto" || method === "pan_backfill";
      })
      .map((log) => log.entityId)
  );

  console.error(
    `[audit-pan-auto-approved] Found ${affectedUserIds.size} users approved via PAN-only methods\n`
  );

  // Fetch user details
  const users = await prisma.user.findMany({
    where: { id: { in: Array.from(affectedUserIds) } },
    select: {
      id: true,
      phone: true,
      name: true,
      kycStatus: true,
      kycVerifiedAt: true,
      createdAt: true,
      kycDocument: {
        select: {
          panVerified: true,
          aadhaarVerified: true,
          panCheckedAt: true,
        },
      },
    },
  });

  // Fetch financial activity
  const contributionData = await prisma.contribution.groupBy({
    by: ["userId"],
    where: { userId: { in: Array.from(affectedUserIds) } },
    _sum: { amountPaise: true },
    _count: { id: true },
  });

  const orderData = await prisma.order.groupBy({
    by: ["userId"],
    where: { userId: { in: Array.from(affectedUserIds) } },
    _sum: { totalAmountPaise: true },
    _count: { id: true },
  });

  const goldBalanceData = await prisma.goldBalance.findMany({
    where: { userId: { in: Array.from(affectedUserIds) } },
    select: {
      userId: true,
      goldBalanceMilligrams: true,
    },
  });

  const contributionMap = new Map(
    contributionData.map((c) => [
      c.userId,
      { sum: c._sum.amountPaise || 0, count: c._count.id },
    ])
  );

  const orderMap = new Map(
    orderData.map((o) => [
      o.userId,
      { sum: o._sum.totalAmountPaise || 0, count: o._count.id },
    ])
  );

  const goldBalanceMap = new Map(
    goldBalanceData.map((g) => [g.userId, g.goldBalanceMilligrams])
  );

  // Output CSV
  console.log(
    "user_id,phone,name,kyc_status,kyc_verified_at,pan_checked_at,aadhaar_verified,contributions_count,contributions_total_paise,orders_count,orders_total_paise,gold_balance_mg,created_at"
  );

  for (const user of users) {
    const contrib = contributionMap.get(user.id) || { sum: 0, count: 0 };
    const order = orderMap.get(user.id) || { sum: 0, count: 0 };
    const goldBalance = goldBalanceMap.get(user.id) || 0;

    console.log(
      [
        user.id,
        user.phone,
        user.name || "",
        user.kycStatus,
        user.kycVerifiedAt?.toISOString() || "",
        user.kycDocument?.panCheckedAt?.toISOString() || "",
        user.kycDocument?.aadhaarVerified ? "yes" : "no",
        contrib.count,
        contrib.sum,
        order.count,
        order.sum,
        goldBalance,
        user.createdAt.toISOString(),
      ].join(",")
    );
  }

  console.error(`\n[audit-pan-auto-approved] CSV output complete`);

  await prisma.$disconnect();
}

main().catch((error) => {
  console.error("[audit-pan-auto-approved] Fatal error:", error);
  process.exit(1);
});
