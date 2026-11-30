-- Add nominee and additional document fields to KycDocument
ALTER TABLE "kyc_documents"
ADD COLUMN "nominee_name" VARCHAR(255),
ADD COLUMN "nominee_relationship" VARCHAR(100),
ADD COLUMN "additional_document_s3_key" VARCHAR(1000),
ADD COLUMN "additional_document_type" VARCHAR(50),
ADD COLUMN "additional_document_verified" BOOLEAN NOT NULL DEFAULT false;

-- Add index for document lookups
CREATE INDEX "idx_kyc_documents_additional_doc" ON "kyc_documents"("additional_document_s3_key");

-- Add comments for clarity
COMMENT ON COLUMN "kyc_documents"."nominee_name" IS 'Name of the nominee (beneficiary)';
COMMENT ON COLUMN "kyc_documents"."nominee_relationship" IS 'Relationship to the account holder (e.g., Spouse, Father, Mother, Child)';
COMMENT ON COLUMN "kyc_documents"."additional_document_s3_key" IS 'S3/R2 key for additional KYC document (address proof, etc.)';
COMMENT ON COLUMN "kyc_documents"."additional_document_type" IS 'Type of additional document (aadhaar_card, voter_id, passport, driving_license, etc.)';
COMMENT ON COLUMN "kyc_documents"."additional_document_verified" IS 'Whether admin has verified the additional document';
