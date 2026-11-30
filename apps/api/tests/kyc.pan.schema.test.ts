import { verifyPanSchema } from "../src/modules/kyc/kyc.schema";

describe("verifyPanSchema", () => {
  it("uppercases and validates PAN format", () => {
    const parsed = verifyPanSchema.parse({
      pan_number: "abcde1234f",
      name: "Rahul Kumar",
    });
    expect(parsed.pan_number).toBe("ABCDE1234F");
  });

  it("rejects malformed PAN before provider call", () => {
    expect(() =>
      verifyPanSchema.parse({ pan_number: "BAD-PAN", name: "Test" })
    ).toThrow();
  });

  it("requires name", () => {
    expect(() => verifyPanSchema.parse({ pan_number: "ABCDE1234F" })).toThrow();
  });

  it("trims name", () => {
    const parsed = verifyPanSchema.parse({
      pan_number: "ABCDE1234F",
      name: "  Rahul Kumar  ",
    });
    expect(parsed.name).toBe("Rahul Kumar");
  });
});
