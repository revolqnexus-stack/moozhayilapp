-- Add pan_hmac column to enforce PAN uniqueness across accounts.
-- This prevents the same PAN from being used to verify multiple accounts.
-- The HMAC is computed from PAN_HMAC_SECRET and the normalized PAN.

ALTER TABLE "kyc_documents" ADD COLUMN "pan_hmac" VARCHAR(64);

-- Create a regular (non-unique) index first. The partial unique index
-- will be created manually AFTER the backfill script runs.
CREATE INDEX "idx_kyc_documents_pan_hmac" ON "kyc_documents"("pan_hmac");

-- DO NOT apply the unique constraint until after running the backfill script:
--   npx tsx scripts/backfill-pan-hmac.ts
-- 
-- Then apply the partial unique constraint manually:
--   npx tsx scripts/apply-pan-hmac-unique-constraint.ts

