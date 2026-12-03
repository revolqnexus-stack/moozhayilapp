-- Additive, nullable columns for the rebuilt address form (no data rewrite).
-- Rollback: ALTER TABLE "addresses" DROP COLUMN "landmark", DROP COLUMN "district", DROP COLUMN "address_type";
ALTER TABLE "addresses" ADD COLUMN "landmark" VARCHAR(255),
ADD COLUMN "district" VARCHAR(100),
ADD COLUMN "address_type" VARCHAR(10);
