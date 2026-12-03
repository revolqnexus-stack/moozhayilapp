import {
  autoPlanName,
  isMeaningfulPlanName,
  resolvePlanName,
} from "../src/modules/goals/goal_name";

describe("plan names", () => {
  const dec2026 = new Date("2026-12-03T00:00:00.000Z");

  it.each(["hj", "uvu", "aaaa", "qwrt", "", "  ", "Crest — Customer"])(
    "rejects junk name %p",
    (name) => {
      expect(isMeaningfulPlanName(name)).toBe(false);
    },
  );

  it.each(["Anu's Wedding Bangles", "Onam gift", "Ring"])(
    "keeps real name %p",
    (name) => {
      expect(isMeaningfulPlanName(name)).toBe(true);
    },
  );

  it("auto-names from scheme and start month", () => {
    expect(autoPlanName("aura", dec2026)).toBe("Aura Plan · Dec 2026");
    expect(resolvePlanName("hj", "crest", dec2026)).toBe("Crest Plan · Dec 2026");
    expect(resolvePlanName("  Onam   gift ", "aura", dec2026)).toBe("Onam gift");
  });
});
