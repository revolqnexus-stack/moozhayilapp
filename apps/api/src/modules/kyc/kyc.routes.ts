import { Router } from "express";
import { authenticate } from "../auth/auth.middleware";
import {
  kycController,
  uploadDocumentMiddleware,
  uploadSelfieMiddleware,
} from "./kyc.controller";
import { isPanMaintenanceMode } from "./kyc.maintenance";
import type { Request, Response, NextFunction } from "express";

export const kycRouter = Router();

kycRouter.use(authenticate);

kycRouter.get("/status", (req, res, next) => {
  void kycController.status(req, res).catch(next);
});

kycRouter.post("/aadhaar/send-otp", (req, res, next) => {
  void kycController.sendAadhaarOtp(req, res).catch(next);
});

kycRouter.post("/aadhaar/verify", (req, res, next) => {
  void kycController.verifyAadhaarOtp(req, res).catch(next);
});

// PAN verification with runtime maintenance mode check
kycRouter.post("/pan/verify", (req: Request, res: Response, next: NextFunction) => {
  void (async () => {
    const inMaintenance = await isPanMaintenanceMode();
    
    if (inMaintenance) {
      res.status(503).json({
        error: {
          code: "MAINTENANCE",
          message: "PAN verification is temporarily unavailable for security maintenance. Please try again later.",
        },
      });
      return;
    }

    await kycController.verifyPan(req, res);
  })().catch(next);
});

kycRouter.post("/bank-account/verify", (req, res, next) => {
  void kycController.verifyBankAccount(req, res).catch(next);
});

kycRouter.post("/selfie", uploadSelfieMiddleware, (req, res, next) => {
  void kycController.uploadSelfie(req, res).catch(next);
});

kycRouter.post("/submit", (req, res, next) => {
  void kycController.submit(req, res).catch(next);
});

// Document upload through the API (used by app builds after 1.0.0+16)
kycRouter.post("/document", uploadDocumentMiddleware, (req, res, next) => {
  void kycController.uploadDocument(req, res).catch(next);
});

// Document upload presigned URL (kept for app builds up to 1.0.0+16)
kycRouter.post("/document/upload-url", (req, res, next) => {
  void kycController.generateDocumentUploadUrl(req, res).catch(next);
});

// Submit KYC with nominee and document
kycRouter.post("/submit-with-nominee", (req, res, next) => {
  void kycController.submitWithNominee(req, res).catch(next);
});

