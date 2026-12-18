import { randomUUID } from "crypto";
import { getKycObjectStorage } from "../storage";

export interface StoredKycFile {
  s3Key: string;
  publicUrl: string;
}

export async function storeKycSelfie(
  userId: string,
  buffer: Buffer,
  mimeType: string,
): Promise<StoredKycFile> {
  const extension = mimeType === "image/png" ? "png" : "jpg";
  const key = `kyc/${userId}/${randomUUID()}.${extension}`;
  const storage = getKycObjectStorage();
  const stored = await storage.putObject({
    key,
    body: buffer,
    contentType: mimeType,
  });

  return {
    s3Key: stored.key,
    publicUrl: stored.publicUrl,
  };
}

export type KycDocumentKind = "jpg" | "png" | "pdf";

/** Detect the real file type from its first bytes; never trust the client's MIME type. */
export function detectKycDocumentKind(buffer: Buffer): KycDocumentKind | null {
  if (buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return "jpg";
  }
  if (
    buffer.length >= 8 &&
    buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))
  ) {
    return "png";
  }
  if (buffer.length >= 5 && buffer.subarray(0, 5).toString("latin1") === "%PDF-") {
    return "pdf";
  }
  return null;
}

const KYC_DOCUMENT_CONTENT_TYPES: Record<KycDocumentKind, string> = {
  jpg: "image/jpeg",
  png: "image/png",
  pdf: "application/pdf",
};

export async function storeKycDocument(
  userId: string,
  buffer: Buffer,
  kind: KycDocumentKind,
): Promise<{ s3Key: string }> {
  const key = `kyc-documents/${userId}/${randomUUID()}.${kind}`;
  const stored = await getKycObjectStorage().putObject({
    key,
    body: buffer,
    contentType: KYC_DOCUMENT_CONTENT_TYPES[kind],
  });
  return { s3Key: stored.key };
}

export async function openKycSelfieStream(
  selfieS3Key: string,
): Promise<NodeJS.ReadableStream | null> {
  return getKycObjectStorage().getObjectStream(selfieS3Key);
}
