const findUnique = jest.fn();

jest.mock("../src/db/prisma", () => ({
  prisma: { serviceablePincode: { findUnique } },
}));

import { addressesService } from "../src/modules/addresses/addresses.service";

describe("pincode serviceability (open delivery)", () => {
  beforeEach(() => findUnique.mockReset());

  it("delivers to any valid pincode without an override row", async () => {
    findUnique.mockResolvedValue(null);
    const result = await addressesService.validatePincode("110001");
    expect(result.serviceable).toBe(true);
    expect(result.estimated_delivery_days).toBe(7);
  });

  it("rejects pincodes starting with 0 without a DB lookup", async () => {
    const result = await addressesService.validatePincode("012345");
    expect(result.serviceable).toBe(false);
    expect(findUnique).not.toHaveBeenCalled();
  });

  it("honours an explicit block in the admin list", async () => {
    findUnique.mockResolvedValue({ serviceable: false });
    const result = await addressesService.validatePincode("686575");
    expect(result.serviceable).toBe(false);
  });

  it("uses override ETA and city when present", async () => {
    findUnique.mockResolvedValue({
      serviceable: true,
      city: "Pala",
      state: "Kerala",
      estimatedDeliveryDays: 2,
      pickupAvailable: true,
    });
    const result = await addressesService.validatePincode("686575");
    expect(result).toMatchObject({
      serviceable: true,
      city: "Pala",
      estimated_delivery_days: 2,
      pickup_available: true,
    });
  });
});
