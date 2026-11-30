import { z } from "zod";

export const sendAadhaarOtpSchema = z.object({
  aadhaar_number: z
    .string()
    .regex(/^\d{12}$/, "Aadhaar must be a 12-digit number"),
});

export const verifyAadhaarOtpSchema = z.object({
  session_id: z.string().uuid(),
  otp: z.string().regex(/^\d{6}$/, "OTP must be 6 digits"),
});

const panPattern = /^[A-Z]{5}[0-9]{4}[A-Z]$/;

export const verifyPanSchema = z.object({
  pan_number: z
    .string()
    .transform((value) => value.trim().toUpperCase())
    .pipe(
      z
        .string()
        .regex(panPattern, "Enter a valid PAN (ABCDE1234F)"),
    ),
  name: z
    .string()
    .min(1, "Name is required for PAN verification")
    .transform((value) => value.trim())
    .pipe(
      z
        .string()
        .min(2, "Name must be at least 2 characters")
        .max(256, "Name must be 256 characters or fewer"),
    ),
});

export function isPanNameMismatch(
  _name: string,
  nameMatchResult: string | null,
  registeredName: string | null,
): boolean {
  // Fail closed: if provider didn't return a name or match result, reject
  if (!nameMatchResult || !registeredName) {
    return true;
  }

  return nameMatchResult.toUpperCase() !== "MATCH";
}

export type SendAadhaarOtpInput = z.infer<typeof sendAadhaarOtpSchema>;
export type VerifyAadhaarOtpInput = z.infer<typeof verifyAadhaarOtpSchema>;
export type VerifyPanInput = z.infer<typeof verifyPanSchema>;

export const verifyBankAccountSchema = z.object({
  account_number: z
    .string()
    .transform((value) => value.replace(/\D/g, ""))
    .pipe(
      z.string().min(12, "Account number is too short").max(20, "Account number is too long"),
    ),
  ifsc: z
    .string()
    .transform((value) => value.toUpperCase())
    .pipe(
      z.string().regex(/^[A-Z]{4}0[A-Z0-9]{6}$/, "Enter a valid IFSC code"),
    ),
  name: z
    .string()
    .optional()
    .transform((value) => {
      const trimmed = value?.trim() ?? "";
      return trimmed.length > 0 ? trimmed : undefined;
    }),
});

export type VerifyBankAccountInput = z.infer<typeof verifyBankAccountSchema>;

// Document upload
export const generateDocumentUploadUrlSchema = z.object({
  content_type: z.enum(["image/jpeg", "image/jpg", "image/png", "application/pdf"]),
  file_size_bytes: z.number().int().positive().max(10 * 1024 * 1024), // 10MB
});

export type GenerateDocumentUploadUrlInput = z.infer<
  typeof generateDocumentUploadUrlSchema
>;

// Submit KYC with nominee and document
export const submitKycWithNomineeSchema = z.object({
  nominee_name: z
    .string()
    .min(2, "Nominee name must be at least 2 characters")
    .max(255, "Nominee name must be 255 characters or fewer")
    .transform((val) => val.trim()),
  nominee_relationship: z
    .string()
    .min(2, "Relationship must be at least 2 characters")
    .max(100, "Relationship must be 100 characters or fewer")
    .transform((val) => val.trim()),
  additional_document_s3_key: z.string().min(1, "Document upload required"),
  additional_document_type: z.enum(["address_proof", "identity_proof", "other"]),
});

export type SubmitKycWithNomineeInput = z.infer<typeof submitKycWithNomineeSchema>;
