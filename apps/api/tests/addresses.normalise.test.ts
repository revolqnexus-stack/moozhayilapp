import { createAddressSchema } from "../src/modules/addresses/addresses.schema";
import {
  normaliseCityDistrict,
  titleCase,
} from "../src/modules/addresses/addresses.service";

describe("address normalisation", () => {
  it("trims and title-cases names", () => {
    expect(titleCase("  eathen   baby ")).toBe("Eathen Baby");
    expect(titleCase("ANNA MARY")).toBe("Anna Mary");
  });

  it("splits 'pala,kottayam' into city and district", () => {
    expect(normaliseCityDistrict("pala,kottayam", null)).toEqual({
      city: "Pala",
      district: "Kottayam",
    });
  });

  it("prefers an explicit district over the split", () => {
    expect(normaliseCityDistrict("pala, kottayam", "idukki")).toEqual({
      city: "Pala",
      district: "Idukki",
    });
  });
});

describe("createAddressSchema", () => {
  const base = {
    full_name: "Priya Menon",
    phone: "+919876543210",
    line1: "12 MG Road",
    city: "Thrissur",
    state: "Kerala",
    pincode: "680001",
  };

  it("accepts null optional fields (mobile sends nulls)", () => {
    const parsed = createAddressSchema.parse({
      ...base,
      label: null,
      line2: null,
      landmark: "",
      address_type: "home",
      is_default: true,
    });
    expect(parsed.label).toBeNull();
    expect(parsed.line2).toBeNull();
    expect(parsed.landmark).toBeNull();
    expect(parsed.address_type).toBe("home");
  });

  it("rejects a 10-digit phone without +91", () => {
    expect(() =>
      createAddressSchema.parse({ ...base, phone: "9876543210" }),
    ).toThrow();
  });
});
