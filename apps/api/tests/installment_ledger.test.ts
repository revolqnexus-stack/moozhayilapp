import {
  buildInstallmentLedger,
  receiptNumberFor,
  type LedgerContributionInput,
  type LedgerGoalInput,
} from "../src/modules/installments/installment_ledger";
import { istToday } from "../src/utils/ist";

const d = (iso: string) => new Date(`${iso}T00:00:00.000Z`);

function aura(overrides: Partial<LedgerGoalInput> = {}): LedgerGoalInput {
  return {
    id: "11111111-1111-4111-8111-111111111111",
    schemeType: "aura",
    status: "active",
    monthlyAmountPaise: 3_200_000,
    durationMonths: 11,
    startDate: d("2026-11-01"),
    nextContributionDate: d("2026-11-01"),
    ...overrides,
  };
}

let seq = 0;
function paid(completedAtIso: string, overrides: Partial<LedgerContributionInput> = {}): LedgerContributionInput {
  seq += 1;
  const id = `aaaaaaa${seq}-0000-4000-8000-000000000000`;
  return {
    id,
    amountPaise: 3_200_000,
    gramsCredited: "5.1282",
    goldRatePerGramPaise: 624_000,
    status: "completed",
    type: "manual",
    contributionMonth: d("2026-11-01"),
    completedAt: new Date(completedAtIso),
    failedAt: null,
    failureReason: null,
    createdAt: new Date(completedAtIso),
    paymentTransaction: {
      id: `bbbbbbb${seq}-0000-4000-8000-000000000000`,
      status: "captured",
      provider: "razorpay",
      providerOrderId: `order_${seq}`,
      providerPaymentId: `pay_${seq}`,
    },
    ...overrides,
  };
}

describe("installment ledger (fixed schemes)", () => {
  it("lists all 11 Aura installments as upcoming before the first due window", () => {
    const ledger = buildInstallmentLedger({
      goal: aura({ startDate: d("2026-12-01"), nextContributionDate: d("2026-12-01") }),
      contributions: [],
      today: d("2026-11-20"),
    });
    expect(ledger.installments).toHaveLength(11);
    expect(ledger.installments[0]).toMatchObject({ number: 1, due_date: "2026-12-01", status: "upcoming" });
    expect(ledger.installments[10]?.due_date).toBe("2027-10-01");
    expect(ledger.summary).toMatchObject({ total_installments: 11, paid_count: 0, remaining_count: 11, next_due_date: "2026-12-01" });
  });

  it("marks the next installment due within 3 days and overdue after the due date", () => {
    const due = buildInstallmentLedger({
      goal: aura({ nextContributionDate: d("2026-12-01") }),
      contributions: [paid("2026-11-02T05:00:00Z")],
      today: d("2026-11-28"),
    });
    expect(due.installments[1]).toMatchObject({ status: "due", due_date: "2026-12-01" });

    const overdue = buildInstallmentLedger({
      goal: aura({ nextContributionDate: d("2026-12-01"), status: "contribution_due" }),
      contributions: [paid("2026-11-02T05:00:00Z")],
      today: d("2026-12-05"),
    });
    expect(overdue.installments[1]).toMatchObject({ status: "overdue", days_overdue: 4 });
    expect(overdue.summary.overdue_count).toBe(1);
  });

  it("shows paid installments with receipt details from the server-verified contribution", () => {
    const row = paid("2026-11-02T05:00:00Z");
    const ledger = buildInstallmentLedger({
      goal: aura({ nextContributionDate: d("2026-12-01") }),
      contributions: [row],
      today: d("2026-11-10"),
    });
    const first = ledger.installments[0];
    expect(first?.status).toBe("paid");
    expect(first?.receipts[0]).toMatchObject({
      amount_paise: 3_200_000,
      grams_credited: "5.1282",
      gold_rate_per_gram_paise: 624_000,
      channel: "app",
      provider_payment_id: row.paymentTransaction?.providerPaymentId,
      transaction_id: row.paymentTransaction?.id,
    });
    expect(ledger.summary).toMatchObject({ paid_count: 1, paid_amount_paise: 3_200_000, grams_paid: "5.1282" });
  });

  it("never counts pending, failed or processing contributions as paid", () => {
    const ledger = buildInstallmentLedger({
      goal: aura(),
      contributions: [
        paid("2026-11-01T05:00:00Z", { status: "pending_payment", completedAt: null, paymentTransaction: null }),
        paid("2026-11-01T06:00:00Z", {
          status: "payment_failed",
          completedAt: null,
          failedAt: new Date("2026-11-01T06:00:00Z"),
          failureReason: "UPI declined",
        }),
      ],
      today: d("2026-11-01"),
    });
    expect(ledger.summary.paid_count).toBe(0);
    expect(ledger.installments[0]).toMatchObject({ status: "due" });
    expect(ledger.installments[0]?.last_failure).toEqual({ at: "2026-11-01T06:00:00.000Z", reason: "UPI declined" });
  });

  it("shows processing while Razorpay has authorized but not captured", () => {
    const ledger = buildInstallmentLedger({
      goal: aura(),
      contributions: [
        paid("2026-11-01T05:00:00Z", {
          status: "pending_payment",
          completedAt: null,
          paymentTransaction: { id: "x", status: "authorized", provider: "razorpay", providerOrderId: "o", providerPaymentId: null },
        }),
      ],
      today: d("2026-11-02"),
    });
    expect(ledger.installments[0]?.status).toBe("processing");
    expect(ledger.summary.has_payment_processing).toBe(true);
  });

  it("marks past unpaid as missed and future as cancelled on a discontinued plan", () => {
    const ledger = buildInstallmentLedger({
      goal: aura({ status: "discontinued", nextContributionDate: d("2026-12-01") }),
      contributions: [paid("2026-11-02T05:00:00Z")],
      today: d("2027-01-15"),
    });
    expect(ledger.installments[1]?.status).toBe("missed");
    expect(ledger.installments[2]?.status).toBe("missed");
    expect(ledger.installments[3]?.status).toBe("cancelled");
    expect(ledger.summary.next_due_date).toBeNull();
  });

  it("labels showroom payments and hides the internal payment id", () => {
    const ledger = buildInstallmentLedger({
      goal: aura({ nextContributionDate: d("2026-12-01") }),
      contributions: [
        paid("2026-11-03T05:00:00Z", {
          paymentTransaction: { id: "t", status: "reconciled", provider: "razorpay", providerOrderId: "showroom:R1", providerPaymentId: "admin_showroom:key" },
        }),
      ],
      today: d("2026-11-10"),
    });
    expect(ledger.receipts[0]).toMatchObject({ channel: "showroom", provider_payment_id: null });
  });

  it("treats Crest as a single advance", () => {
    const ledger = buildInstallmentLedger({
      goal: aura({ schemeType: "crest", durationMonths: 1 }),
      contributions: [],
      today: d("2026-11-01"),
    });
    expect(ledger.installments).toHaveLength(1);
    expect(ledger.summary.total_installments).toBe(1);
  });
});

describe("installment ledger (Gold Nidhi, flexible)", () => {
  const nidhi = aura({ schemeType: "gold_nidhi", durationMonths: 999, monthlyAmountPaise: 100_000, startDate: d("2026-09-01") });

  it("groups deposits by IST month and flags partial months", () => {
    const ledger = buildInstallmentLedger({
      goal: nidhi,
      contributions: [
        paid("2026-09-10T05:00:00Z", { amountPaise: 100_000 }),
        paid("2026-10-10T05:00:00Z", { amountPaise: 50_000 }),
      ],
      today: d("2026-11-12"),
    });
    const byMonth = Object.fromEntries(ledger.installments.map((row) => [row.due_date.slice(0, 7), row.status]));
    expect(byMonth).toEqual({
      "2026-09": "paid",
      "2026-10": "partially_paid",
      "2026-11": "due",
      "2026-12": "upcoming",
    });
    expect(ledger.open_ended).toBe(true);
    expect(ledger.summary.total_installments).toBeNull();
    expect(ledger.summary.paid_amount_paise).toBe(150_000);
  });

  it("assigns a deposit made late evening UTC to the next IST day/month", () => {
    // 2026-10-31 19:00 UTC is 2026-11-01 00:30 IST.
    const ledger = buildInstallmentLedger({
      goal: nidhi,
      contributions: [paid("2026-10-31T19:00:00Z", { amountPaise: 100_000 })],
      today: d("2026-11-12"),
    });
    const nov = ledger.installments.find((row) => row.due_date.startsWith("2026-11"));
    expect(nov?.status).toBe("paid");
  });
});

describe("receipts and IST", () => {
  it("builds receipt numbers from the IST payment date", () => {
    expect(receiptNumberFor("abcdef12-3456-4789-8abc-def012345678", new Date("2026-10-31T19:00:00Z"))).toBe(
      "MZ-20261101-ABCDEF12",
    );
  });

  it("computes the IST calendar day", () => {
    expect(istToday(new Date("2026-11-30T18:29:59Z")).toISOString()).toBe("2026-11-30T00:00:00.000Z");
    expect(istToday(new Date("2026-11-30T18:30:00Z")).toISOString()).toBe("2026-12-01T00:00:00.000Z");
  });
});
