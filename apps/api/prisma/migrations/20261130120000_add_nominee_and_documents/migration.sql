-- AlterTable
ALTER TABLE "kyc_documents" ADD COLUMN     "nominee_name" VARCHAR(255),
ADD COLUMN     "nominee_relationship" VARCHAR(100),
ADD COLUMN     "additional_document_s3_key" VARCHAR(1000),
ADD COLUMN     "additional_document_type" VARCHAR(50),
ADD COLUMN     "additional_document_verified" BOOLEAN NOT NULL DEFAULT false;

-- CreateIndex
CREATE INDEX "idx_kyc_documents_additional_doc" ON "kyc_documents"("additional_document_s3_key");
