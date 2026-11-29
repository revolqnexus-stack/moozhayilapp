import { api } from "../api";

export interface CustomerRef {
  id: string;
  name: string | null;
  phone: string;
}

export interface LedgerReceipt {
  receipt_number: string;
  contribution_id: string;
  amount_paise: number;
  grams_credited: string | null;
  gold_rate_per_gram_paise: number;
  paid_at: string;
  channel: "app" | "showroom";
  transaction_id: string | null;
  provider_payment_id: string | null;
  provider_order_id: string | null;
}

export interface LedgerInstallment {
  number: number;
  due_date: string;
  status:
    | "paid"
    | "partially_paid"
    | "processing"
    | "due"
    | "overdue"
    | "upcoming"
    | "missed"
    | "cancelled";
  amount_due_paise: number;
  amount_paid_paise: number;
  days_overdue: number;
  receipts: LedgerReceipt[];
  last_failure: { at: string; reason: string | null } | null;
}

export interface InstallmentLedger {
  goal_id: string;
  scheme_type: string;
  open_ended: boolean;
  summary: {
    total_installments: number | null;
    paid_count: number;
    remaining_count: number | null;
    paid_amount_paise: number;
    grams_paid: string;
    next_due_date: string | null;
    overdue_count: number;
    has_payment_processing: boolean;
    plan_status: string;
  };
  installments: LedgerInstallment[];
  receipts: LedgerReceipt[];
}

export interface InstallmentsOverview {
  ist_today: string;
  overdue: Array<{
    goal_id: string;
    goal_name: string;
    scheme_type: string;
    status: string;
    amount_paise: number;
    amount_display: string;
    due_date: string;
    days_overdue: number;
    customer: CustomerRef;
  }>;
  failed_payments: Array<{
    contribution_id: string;
    amount_display: string;
    failed_at: string | null;
    reason: string | null;
    provider_order_id: string | null;
    goal: { id: string; name: string; scheme_type: string };
    customer: CustomerRef;
  }>;
  reminders: Array<{
    id: string;
    title: string;
    body: string;
    sent: boolean;
    sent_at: string | null;
    created_at: string;
    kind: string | null;
    goal_id: string | null;
    customer: CustomerRef;
  }>;
  cron_runs: Array<{
    id: string;
    at: string;
    status: string | null;
    result: {
      job?: string;
      duration_ms?: number;
      tasks?: Array<{ name: string; ok: boolean; error?: string; result?: unknown }>;
    } | null;
  }>;
  orphan_payments: Array<{ id: string; at: string; detail: Record<string, unknown> | null }>;
}

export function fetchInstallmentsOverview() {
  return api<InstallmentsOverview>("/v1/admin/installments/overview");
}

export function fetchGoalLedger(goalId: string) {
  return api<InstallmentLedger>(`/v1/admin/goals/${goalId}/ledger`);
}

export function formatRupees(paise: number): string {
  return `₹${(paise / 100).toLocaleString("en-IN", { maximumFractionDigits: 2 })}`;
}

export function formatIst(iso: string | null): string {
  if (!iso) return "—";
  return new Date(iso).toLocaleString("en-IN", {
    timeZone: "Asia/Kolkata",
    day: "numeric",
    month: "short",
    year: "numeric",
    hour: "numeric",
    minute: "2-digit",
  });
}

export function installmentTone(
  status: LedgerInstallment["status"],
): "success" | "pending" | "warning" | "error" | "neutral" | "active" {
  switch (status) {
    case "paid":
      return "success";
    case "processing":
      return "active";
    case "due":
    case "partially_paid":
      return "warning";
    case "overdue":
    case "missed":
      return "error";
    default:
      return "neutral";
  }
}
