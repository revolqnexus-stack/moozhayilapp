import type { Request, Response } from "express";
import type { RequestHandler } from "express";
import multer from "multer";
import { z } from "zod";
import { AppError } from "../../middleware/error.middleware";
import {
  sendAadhaarOtpSchema,
  verifyAadhaarOtpSchema,
  verifyBankAccountSchema,
  verifyPanSchema,
} from "./kyc.schema";
import { kycService } from "./kyc.service";

function requireUserId(req: Request): string {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Missing access token");
  }

  return req.user.userId;
}

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024, files: 1 },
});

const documentUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024, files: 1 },
});

export const uploadDocumentMiddleware: RequestHandler = (req, res, next) => {
  documentUpload.single("document")(req, res, (error) => {
    if (error instanceof multer.MulterError) {
      next(new AppError(422, "UNPROCESSABLE", error.message));
      return;
    }

    if (error) {
      next(error);
      return;
    }

    next();
  });
};

export const uploadSelfieMiddleware: RequestHandler = (req, res, next) => {
  upload.single("selfie")(req, res, (error) => {
    if (error instanceof multer.MulterError) {
      next(new AppError(422, "UNPROCESSABLE", error.message));
      return;
    }

    if (error) {
      next(error);
      return;
    }

    next();
  });
};

export class KycController {
  async status(req: Request, res: Response): Promise<void> {
    res.status(200).json(await kycService.getStatus(requireUserId(req)));
  }

  async sendAadhaarOtp(req: Request, res: Response): Promise<void> {
    const input = sendAadhaarOtpSchema.parse(req.body);
    res
      .status(200)
      .json(await kycService.sendAadhaarOtp(requireUserId(req), input));
  }

  async verifyAadhaarOtp(req: Request, res: Response): Promise<void> {
    const input = verifyAadhaarOtpSchema.parse(req.body);
    res
      .status(200)
      .json(await kycService.verifyAadhaarOtp(requireUserId(req), input));
  }

  async verifyPan(req: Request, res: Response): Promise<void> {
    const parsed = verifyPanSchema.safeParse(req.body);
    if (!parsed.success) {
      const fields = parsed.error.flatten().fieldErrors;
      const panMessage =
        fields.pan_number?.[0] ?? "Enter a valid PAN (ABCDE1234F)";
      const nameMessage = fields.name?.[0];
      throw new AppError(400, "BAD_REQUEST", nameMessage ?? panMessage, {
        fields: {
          ...(fields.pan_number ? { pan: panMessage } : {}),
          ...(nameMessage ? { name: nameMessage } : {}),
        },
      });
    }

    res.status(200).json(await kycService.verifyPan(requireUserId(req), parsed.data));
  }

  async verifyBankAccount(req: Request, res: Response): Promise<void> {
    const input = verifyBankAccountSchema.parse(req.body);
    res
      .status(200)
      .json(await kycService.verifyBankAccount(requireUserId(req), input));
  }

  async uploadSelfie(req: Request, res: Response): Promise<void> {
    const file = req.file;
    if (!file) {
      throw new AppError(422, "UNPROCESSABLE", "Selfie file is required");
    }

    res.status(200).json(
      await kycService.uploadSelfie(requireUserId(req), {
        buffer: file.buffer,
        mimetype: file.mimetype,
        size: file.size,
      }),
    );
  }

  async uploadDocument(req: Request, res: Response): Promise<void> {
    const file = req.file;
    if (!file) {
      throw new AppError(422, "UNPROCESSABLE", "Document file is required");
    }

    res.status(200).json(
      await kycService.uploadDocument(requireUserId(req), {
        buffer: file.buffer,
        size: file.size,
      }),
    );
  }

  async submit(req: Request, res: Response): Promise<void> {
    z.object({}).parse(req.body ?? {});
    res.status(200).json(await kycService.submit(requireUserId(req)));
  }

  async generateDocumentUploadUrl(req: Request, res: Response): Promise<void> {
    const input = z.object({
      content_type: z.enum(["image/jpeg", "image/jpg", "image/png", "application/pdf"]),
      file_size_bytes: z.number().int().positive().max(10 * 1024 * 1024),
    }).parse(req.body);

    const { kycDocumentUploadService } = await import("./kyc_document_upload.service");
    
    res.status(200).json(
      await kycDocumentUploadService.generatePresignedUploadUrl({
        userId: requireUserId(req),
        contentType: input.content_type,
        fileSizeBytes: input.file_size_bytes,
      }),
    );
  }

  async submitWithNominee(req: Request, res: Response): Promise<void> {
    const input = z.object({
      nominee_name: z.string().min(2).max(255).transform((val) => val.trim()),
      nominee_relationship: z.string().min(2).max(100).transform((val) => val.trim()),
      additional_document_s3_key: z.string().min(1),
      additional_document_type: z.enum(["address_proof", "identity_proof", "other"]),
    }).parse(req.body);

    res.status(200).json(await kycService.submitWithNominee(requireUserId(req), input));
  }
}

export const kycController = new KycController();
