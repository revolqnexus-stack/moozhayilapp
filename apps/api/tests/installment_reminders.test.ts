import {
  reminderIdempotencyKey,
  reminderTemplateKey,
  selectFixedReminder,
  selectNidhiReminder,
} from "../src/modules/installments/installment_reminders";

const d = (iso: string) => new Date(`${iso}T00:00:00.000Z`);

describe("installment reminder windows (IST date-only)", () => {
  const due = d("2026-12-10");
  const cases: Array<[string, string | null]> = [
    ["2026-12-06", null],
    ["2026-12-07", "due_soon"],
    ["2026-12-09", "due_soon"],
    ["2026-12-10", "due_today"],
    ["2026-12-11", "due_today"],
    ["2026-12-12", "overdue_2d"],
    ["2026-12-16", "overdue_2d"],
    ["2026-12-17", "overdue_7d"],
    ["2026-12-23", "overdue_7d"],
    ["2026-12-24", null],
  ];

  it.each(cases)("on %s selects %s", (today, expected) => {
    expect(selectFixedReminder({ dueDate: due, today: d(today) })).toBe(expected);
  });

  it("works across month boundaries", () => {
    expect(selectFixedReminder({ dueDate: d("2027-01-01"), today: d("2026-12-29") })).toBe("due_soon");
  });

  it("keys reminders by goal, due date and kind so reruns never double-send", () => {
    const a = reminderIdempotencyKey({ goalId: "g1", kind: "due_soon", dueDate: due });
    expect(a).toBe("installment_reminder:g1:2026-12-10:due_soon");
    expect(reminderIdempotencyKey({ goalId: "g1", kind: "due_soon", dueDate: due })).toBe(a);
    // After payment the next due date moves, so the next cycle gets new keys.
    expect(reminderIdempotencyKey({ goalId: "g1", kind: "due_soon", dueDate: d("2027-01-10") })).not.toBe(a);
  });

  it("maps kinds to templates", () => {
    expect(reminderTemplateKey("overdue_7d")).toBe("installment_overdue");
    expect(reminderTemplateKey("nidhi_month_end")).toBe("nidhi_monthly_nudge");
  });
});

describe("Gold Nidhi nudges", () => {
  const start = d("2026-09-15");

  it("nudges early and late in the month when nothing was deposited", () => {
    expect(selectNidhiReminder({ startDate: start, today: d("2026-11-02"), depositedThisMonth: false })).toBe("nidhi_month_start");
    expect(selectNidhiReminder({ startDate: start, today: d("2026-11-26"), depositedThisMonth: false })).toBe("nidhi_month_end");
    expect(selectNidhiReminder({ startDate: start, today: d("2026-11-15"), depositedThisMonth: false })).toBeNull();
  });

  it("stays quiet after a deposit and in the first month", () => {
    expect(selectNidhiReminder({ startDate: start, today: d("2026-11-26"), depositedThisMonth: true })).toBeNull();
    expect(selectNidhiReminder({ startDate: start, today: d("2026-09-26"), depositedThisMonth: false })).toBeNull();
  });

  it("keys monthly nudges by month", () => {
    expect(reminderIdempotencyKey({ goalId: "g", kind: "nidhi_month_end", dueDate: d("2026-11-01") })).toBe(
      "installment_reminder:g:2026-11:nidhi_month_end",
    );
  });
});
