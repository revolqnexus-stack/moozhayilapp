import { z } from "zod";

const phoneSchema = z
  .string()
  .trim()
  .regex(/^\+91[6-9]\d{9}$/, "Phone must be a valid Indian mobile number");

const pincodeSchema = z.string().trim().regex(/^\d{6}$/, "Pincode must be 6 digits");

/** Optional text: clients may send null, "" or omit the key. */
const optionalText = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .nullish()
    .transform((value) => (value ? value : null));

export const ADDRESS_TYPES = ["home", "work", "other"] as const;

export const createAddressSchema = z.object({
  label: optionalText(50),
  full_name: z.string().trim().min(2).max(100),
  phone: phoneSchema,
  line1: z.string().trim().min(1).max(255),
  line2: optionalText(255),
  landmark: optionalText(255),
  city: z.string().trim().min(2).max(100),
  district: optionalText(100),
  state: z.string().trim().min(2).max(100),
  pincode: pincodeSchema,
  address_type: z.enum(ADDRESS_TYPES).nullish(),
  is_default: z.boolean().optional(),
});

export const updateAddressSchema = createAddressSchema.partial();

export const validatePincodeSchema = z.object({
  pincode: pincodeSchema,
});

export type CreateAddressInput = z.infer<typeof createAddressSchema>;
export type UpdateAddressInput = z.infer<typeof updateAddressSchema>;
