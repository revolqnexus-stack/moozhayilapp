import { prisma } from "../../db/prisma";
import { loadEnv } from "../../config/env";

let uniqueIndexVerified: boolean | null = null;

/**
 * Check if PAN verification is under maintenance.
 * 
 * This is evaluated at RUNTIME, not at startup, so changing the
 * KYC_PAN_MAINTENANCE env var in Render will take effect after
 * the next request (no restart required for the flag itself).
 * 
 * However, in production we also verify the unique index exists
 * in PostgreSQL before allowing PAN verification. This check is
 * cached after first success.
 */
export async function isPanMaintenanceMode(): Promise<boolean> {
  const env = loadEnv();
  
  // Check environment flag (runtime evaluation)
  if (env.NODE_ENV !== "production") {
    // Dev/test: use env flag only
    return process.env.KYC_PAN_MAINTENANCE === "true";
  }

  // Production: check env flag AND database index existence
  const envFlag = process.env.KYC_PAN_MAINTENANCE === "true";
  
  if (envFlag) {
    // Explicitly in maintenance mode
    return true;
  }

  // Not explicitly in maintenance, but verify index exists
  if (uniqueIndexVerified === true) {
    // Previously verified, don't check again
    return false;
  }

  try {
    // Check if the partial unique index exists in PostgreSQL
    const result = await prisma.$queryRaw<Array<{ exists: boolean }>>`
      SELECT EXISTS (
        SELECT 1 FROM pg_indexes 
        WHERE schemaname = 'public'
          AND tablename = 'kyc_documents' 
          AND indexname = 'uniq_kyc_documents_pan_hmac'
      ) as exists;
    `;

    const indexExists = result[0]?.exists === true;

    if (indexExists) {
      // Index verified, cache the result
      uniqueIndexVerified = true;
      return false;
    } else {
      // Index doesn't exist yet - stay in maintenance mode
      console.warn(
        "[kyc.maintenance] PAN verification blocked: unique index 'uniq_kyc_documents_pan_hmac' not found. " +
        "Run: npx tsx scripts/apply-pan-hmac-unique-constraint.ts"
      );
      return true;
    }
  } catch (error) {
    console.error("[kyc.maintenance] Failed to verify unique index:", error);
    // Fail safe: if we can't verify the index, stay in maintenance mode
    return true;
  }
}

/**
 * Reset the cached index verification state.
 * Call this after manually applying the unique index.
 */
export function resetMaintenanceCache(): void {
  uniqueIndexVerified = null;
}
