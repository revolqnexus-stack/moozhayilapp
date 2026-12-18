import { detectKycDocumentKind } from "../src/utils/kyc_storage";

describe("detectKycDocumentKind", () => {
  it("detects JPEG, PNG and PDF from their first bytes", () => {
    expect(detectKycDocumentKind(Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00]))).toBe("jpg");
    expect(
      detectKycDocumentKind(
        Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00]),
      ),
    ).toBe("png");
    expect(detectKycDocumentKind(Buffer.from("%PDF-1.7\n"))).toBe("pdf");
  });

  it("rejects anything else, whatever the client claims", () => {
    expect(detectKycDocumentKind(Buffer.from("<html></html>"))).toBeNull();
    expect(detectKycDocumentKind(Buffer.from("GIF89a"))).toBeNull();
    expect(detectKycDocumentKind(Buffer.alloc(0))).toBeNull();
  });
});
