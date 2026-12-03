-- Duplicate of 20261130100000_add_nominee_and_documents (same columns and
-- index). Both are already recorded as applied in production, so this file
-- is kept but made idempotent: on a fresh database (CI, new environments)
-- the earlier migration creates everything and this one is a no-op.

-- AlterTable
ALTER TABLE "kyc_documents" ADD COLUMN IF NOT EXISTS "nominee_name" VARCHAR(255),
ADD COLUMN IF NOT EXISTS "nominee_relationship" VARCHAR(100),
ADD COLUMN IF NOT EXISTS "additional_document_s3_key" VARCHAR(1000),
ADD COLUMN IF NOT EXISTS "additional_document_type" VARCHAR(50),
ADD COLUMN IF NOT EXISTS "additional_document_verified" BOOLEAN NOT NULL DEFAULT false;

-- CreateIndex
CREATE INDEX IF NOT EXISTS "idx_kyc_documents_additional_doc" ON "kyc_documents"("additional_document_s3_key");
