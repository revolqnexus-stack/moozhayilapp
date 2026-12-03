import type { Prisma } from "@prisma/client";
import { prisma } from "../../db/prisma";
import { DEFAULT_DELIVERY_DAYS } from "../../config/orders.constants";
import { AppError } from "../../middleware/error.middleware";
import type { CreateAddressInput, UpdateAddressInput } from "./addresses.schema";

type AddressRow = {
  id: string;
  label: string | null;
  fullName: string;
  phone: string;
  line1: string;
  line2: string | null;
  landmark: string | null;
  city: string;
  district: string | null;
  state: string;
  pincode: string;
  addressType: string | null;
  isDefault: boolean;
};

function addressDto(address: AddressRow) {
  return {
    id: address.id,
    label: address.label,
    full_name: address.fullName,
    phone: address.phone,
    line1: address.line1,
    line2: address.line2,
    landmark: address.landmark,
    city: address.city,
    district: address.district,
    state: address.state,
    pincode: address.pincode,
    address_type: address.addressType,
    is_default: address.isDefault,
  };
}

const LOWER_WORDS = new Set(["of", "and", "the", "near", "opp", "po"]);

/** "eathen  baby" → "Eathen Baby"; keeps short words like "of" lower-case. */
export function titleCase(value: string): string {
  return value
    .trim()
    .replace(/\s+/g, " ")
    .split(" ")
    .map((word, index) => {
      const lower = word.toLowerCase();
      if (index > 0 && LOWER_WORDS.has(lower)) return lower;
      return lower.charAt(0).toUpperCase() + lower.slice(1);
    })
    .join(" ");
}

/**
 * "pala,kottayam" typed into City → city "Pala", district "Kottayam".
 * An explicit district always wins over the split.
 */
export function normaliseCityDistrict(
  city: string,
  district: string | null | undefined,
): { city: string; district: string | null } {
  const parts = city
    .split(",")
    .map((part) => part.trim())
    .filter(Boolean);
  const cityPart = parts[0] ?? city;
  const districtPart = district?.trim() || parts[1] || null;
  return {
    city: titleCase(cityPart),
    district: districtPart ? titleCase(districtPart) : null,
  };
}

export class AddressesService {
  async list(userId: string) {
    const addresses = await prisma.address.findMany({
      where: { userId, deletedAt: null },
      orderBy: [{ isDefault: "desc" }, { createdAt: "desc" }],
    });

    return { addresses: addresses.map(addressDto) };
  }

  async create(userId: string, input: CreateAddressInput) {
    await this.ensureServiceablePincode(input.pincode);
    const place = normaliseCityDistrict(input.city, input.district);

    const address = await prisma.$transaction(async (tx) => {
      const existing = await tx.address.count({
        where: { userId, deletedAt: null },
      });
      const makeDefault = existing === 0 || input.is_default === true;
      if (makeDefault) {
        await this.clearDefault(tx, userId);
      }

      return tx.address.create({
        data: {
          userId,
          label: input.label,
          fullName: titleCase(input.full_name),
          phone: input.phone,
          line1: input.line1.trim(),
          line2: input.line2,
          landmark: input.landmark,
          city: place.city,
          district: place.district,
          state: titleCase(input.state),
          pincode: input.pincode,
          addressType: input.address_type ?? null,
          isDefault: makeDefault,
        },
      });
    });

    return addressDto(address);
  }

  async update(userId: string, addressId: string, input: UpdateAddressInput) {
    const existing = await prisma.address.findFirst({
      where: { id: addressId, userId, deletedAt: null },
    });

    if (!existing) {
      throw new AppError(404, "NOT_FOUND", "Address does not exist");
    }

    if (input.pincode) {
      await this.ensureServiceablePincode(input.pincode);
    }

    const place =
      input.city !== undefined
        ? normaliseCityDistrict(input.city, input.district ?? existing.district)
        : null;

    const address = await prisma.$transaction(async (tx) => {
      if (input.is_default === true && !existing.isDefault) {
        await this.clearDefault(tx, userId);
      }

      return tx.address.update({
        where: { id: addressId },
        data: {
          ...(input.label !== undefined ? { label: input.label } : {}),
          ...(input.full_name !== undefined
            ? { fullName: titleCase(input.full_name) }
            : {}),
          ...(input.phone !== undefined ? { phone: input.phone } : {}),
          ...(input.line1 !== undefined ? { line1: input.line1.trim() } : {}),
          ...(input.line2 !== undefined ? { line2: input.line2 } : {}),
          ...(input.landmark !== undefined ? { landmark: input.landmark } : {}),
          ...(place ? { city: place.city, district: place.district } : {}),
          ...(place === null && input.district !== undefined
            ? { district: input.district ? titleCase(input.district) : null }
            : {}),
          ...(input.state !== undefined ? { state: titleCase(input.state) } : {}),
          ...(input.pincode !== undefined ? { pincode: input.pincode } : {}),
          ...(input.address_type !== undefined
            ? { addressType: input.address_type ?? null }
            : {}),
          ...(input.is_default === true ? { isDefault: true } : {}),
        },
      });
    });

    return addressDto(address);
  }

  async remove(userId: string, addressId: string) {
    const existing = await prisma.address.findFirst({
      where: { id: addressId, userId, deletedAt: null },
    });

    if (!existing) {
      throw new AppError(404, "NOT_FOUND", "Address does not exist");
    }

    await prisma.$transaction(async (tx) => {
      await tx.address.update({
        where: { id: addressId },
        data: { deletedAt: new Date(), isDefault: false },
      });

      // Keep exactly one default: promote the newest remaining address.
      if (existing.isDefault) {
        const next = await tx.address.findFirst({
          where: { userId, deletedAt: null },
          orderBy: { createdAt: "desc" },
        });
        if (next) {
          await tx.address.update({
            where: { id: next.id },
            data: { isDefault: true },
          });
        }
      }
    });

    return { success: true };
  }

  async validatePincode(pincode: string) {
    const unserviceable = {
      serviceable: false,
      city: null,
      state: null,
      estimated_delivery_days: null,
      pickup_available: false,
    };

    // Indian pincodes are 6 digits and never start with 0.
    if (!/^[1-9]\d{5}$/.test(pincode)) {
      return unserviceable;
    }

    const record = await prisma.serviceablePincode.findUnique({
      where: { pincode },
    });

    // No override row: deliverable with the default estimate.
    if (!record) {
      return {
        serviceable: true,
        city: null,
        state: null,
        estimated_delivery_days: DEFAULT_DELIVERY_DAYS,
        pickup_available: false,
      };
    }

    // Explicit block from the admin pincode list.
    if (!record.serviceable) {
      return unserviceable;
    }

    return {
      serviceable: true,
      city: record.city,
      state: record.state,
      estimated_delivery_days:
        record.estimatedDeliveryDays ?? DEFAULT_DELIVERY_DAYS,
      pickup_available: record.pickupAvailable,
    };
  }

  private async clearDefault(tx: Prisma.TransactionClient, userId: string) {
    await tx.address.updateMany({
      where: { userId, deletedAt: null, isDefault: true },
      data: { isDefault: false },
    });
  }

  private async ensureServiceablePincode(pincode: string) {
    const result = await this.validatePincode(pincode);
    if (!result.serviceable) {
      throw new AppError(
        400,
        "PINCODE_NOT_SERVICEABLE",
        "We don\u2019t deliver to this pincode yet",
      );
    }
  }
}

export const addressesService = new AddressesService();
