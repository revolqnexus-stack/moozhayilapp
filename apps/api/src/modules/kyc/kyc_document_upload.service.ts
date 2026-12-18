import { PutObjectCommand, S3Client } from "@aws-sdk/client-s3";
import { getSignedUrl } from "@aws-sdk/s3-request-presigner";
import { randomUUID } from "crypto";
import { loadEnv } from "../../config/env";
import { AppError } from "../../middleware/error.middleware";

const ALLOWED_DOCUMENT_TYPES = [
  "image/jpeg",
  "image/jpg",
  "image/png",
  "application/pdf",
] as const;

const MAX_DOCUMENT_SIZE_BYTES = 10 * 1024 * 1024; // 10MB

export class KycDocumentUploadService {
  private readonly client: S3Client;
  private readonly bucket: string;

  constructor() {
    const env = loadEnv();

    if (env.STORAGE_BACKEND !== "s3") {
      throw new Error("S3 storage backend required for KYC documents");
    }

    if (!env.S3_BUCKET || !env.S3_ACCESS_KEY_ID || !env.S3_SECRET_ACCESS_KEY) {
      throw new Error("S3 credentials not configured");
    }

    this.bucket = env.S3_BUCKET;
    this.client = new S3Client({
      region: env.S3_REGION,
      endpoint: env.S3_ENDPOINT,
      credentials: {
        accessKeyId: env.S3_ACCESS_KEY_ID,
        secretAccessKey: env.S3_SECRET_ACCESS_KEY,
      },
      forcePathStyle: env.S3_FORCE_PATH_STYLE === true,
      // Presigned PUTs are signed before the body exists. With the SDK's default
      // ("WHEN_SUPPORTED") it bakes the CRC32 of an empty body into the URL, so
      // the real upload fails with a checksum mismatch.
      requestChecksumCalculation: "WHEN_REQUIRED",
    });
  }

  /**
   * Generate a presigned URL for document upload.
   * Client uploads directly to S3, then calls backend to record the s3_key.
   */
  async generatePresignedUploadUrl(params: {
    userId: string;
    contentType: string;
    fileSizeBytes: number;
  }): Promise<{ upload_url: string; s3_key: string }> {
    const { userId, contentType, fileSizeBytes } = params;

    // Validate content type
    if (!(ALLOWED_DOCUMENT_TYPES as readonly string[]).includes(contentType)) {
      throw new AppError(
        400,
        "BAD_REQUEST",
        `Document must be JPG, PNG, or PDF. Got: ${contentType}`,
      );
    }

    // Validate file size
    if (fileSizeBytes > MAX_DOCUMENT_SIZE_BYTES) {
      throw new AppError(
        400,
        "BAD_REQUEST",
        `Document size must be under 10MB. Got: ${(fileSizeBytes / 1024 / 1024).toFixed(2)}MB`,
      );
    }

    // Generate unique S3 key
    const fileId = randomUUID();
    const extension = this.getExtensionFromContentType(contentType);
    const s3Key = `kyc-documents/${userId}/${fileId}.${extension}`;

    // Create presigned PUT URL (5 minute expiry)
    const command = new PutObjectCommand({
      Bucket: this.bucket,
      Key: s3Key,
      ContentType: contentType,
      ContentLength: fileSizeBytes,
    });

    const uploadUrl = await getSignedUrl(this.client, command, {
      expiresIn: 300, // 5 minutes
    });

    return { upload_url: uploadUrl, s3_key: s3Key };
  }

  private getExtensionFromContentType(contentType: string): string {
    switch (contentType) {
      case "image/jpeg":
      case "image/jpg":
        return "jpg";
      case "image/png":
        return "png";
      case "application/pdf":
        return "pdf";
      default:
        return "bin";
    }
  }
}

export const kycDocumentUploadService = new KycDocumentUploadService();
