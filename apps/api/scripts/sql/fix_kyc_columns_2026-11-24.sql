-- One-off repair for production (2026-11-24).
-- Prisma's migration history and the real kyc_documents columns had drifted:
--   20261022120000_kyc_pan_stampmitra_audit  -> columns existed, not recorded
--   20261022140000_kyc_bank_stampmitra_audit -> not recorded, columns unknown
--   20261022150000_pan_verification_audit    -> recorded, columns missing
-- Additive only: every column uses IF NOT EXISTS, nothing is dropped or changed.
BEGIN;

ALTER TABLE "kyc_documents"
  -- 20261022150000_pan_verification_audit (missing; breaks GET /kyc/status)
  ADD COLUMN IF NOT EXISTS "pan_reference_id" VARCHAR(64),
  ADD COLUMN IF NOT EXISTS "pan_valid" BOOLEAN,
  ADD COLUMN IF NOT EXISTS "pan_checked_at" TIMESTAMPTZ(6),
  -- 20261022120000_kyc_pan_stampmitra_audit
  ADD COLUMN IF NOT EXISTS "pan_verification_reference_id" VARCHAR(64),
  ADD COLUMN IF NOT EXISTS "pan_verification_valid" BOOLEAN,
  ADD COLUMN IF NOT EXISTS "pan_verified_at" TIMESTAMPTZ(6),
  -- 20261022140000_kyc_bank_stampmitra_audit
  ADD COLUMN IF NOT EXISTS "bank_account_number_encrypted" TEXT,
  ADD COLUMN IF NOT EXISTS "bank_ifsc_encrypted" TEXT,
  ADD COLUMN IF NOT EXISTS "bank_verified" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS "bank_verification_reference_id" VARCHAR(64),
  ADD COLUMN IF NOT EXISTS "bank_verification_valid" BOOLEAN,
  ADD COLUMN IF NOT EXISTS "bank_verified_at" TIMESTAMPTZ(6),
  ADD COLUMN IF NOT EXISTS "name_at_bank_encrypted" TEXT;

COMMIT;
