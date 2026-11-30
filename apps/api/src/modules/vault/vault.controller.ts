import type { Request, Response } from "express";
import { z } from "zod";
import { AppError } from "../../middleware/error.middleware";
import { addVaultItemSchema } from "./vault.schema";
import { vaultService } from "./vault.service";

function requireUserId(req: Request): string {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Missing access token");
  }

  return req.user.userId;
}

export class VaultController {
  async list(req: Request, res: Response): Promise<void> {
    const userId = requireUserId(req);
    console.log('[VAULT] GET /vault - User:', userId);
    const result = await vaultService.list(userId);
    console.log('[VAULT] GET /vault - Returning', result.count, 'items');
    res.status(200).json(result);
  }

  async add(req: Request, res: Response): Promise<void> {
    const input = addVaultItemSchema.parse(req.body);
    const userId = requireUserId(req);
    console.log('[VAULT] POST /vault - User:', userId, 'Product:', input.product_id);
    const result = await vaultService.add(userId, input.product_id);
    console.log('[VAULT] POST /vault - Success, item ID:', result.vault_item.id);
    res.status(201).json(result);
  }

  async remove(req: Request, res: Response): Promise<void> {
    const itemId = z.string().uuid().parse(req.params.itemId);
    res.status(200).json(await vaultService.remove(requireUserId(req), itemId));
  }

  async removeByProduct(req: Request, res: Response): Promise<void> {
    const productId = z.string().uuid().parse(req.params.productId);
    res
      .status(200)
      .json(await vaultService.removeByProductId(requireUserId(req), productId));
  }
}

export const vaultController = new VaultController();
