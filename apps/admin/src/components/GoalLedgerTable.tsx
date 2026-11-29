import { useEffect, useState } from "react";
import {
  fetchGoalLedger,
  formatIst,
  formatRupees,
  installmentTone,
  type InstallmentLedger,
} from "../api/installments";
import { LoadingState } from "./LoadingState";
import { StatusBadge } from "./StatusBadge";

/** Month-by-month schedule for one plan, from GET /v1/admin/goals/:id/ledger. */
export function GoalLedgerTable({ goalId }: { goalId: string }) {
  const [ledger, setLedger] = useState<InstallmentLedger | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    setLedger(null);
    setError(null);
    fetchGoalLedger(goalId)
      .then((result) => {
        if (active) setLedger(result);
      })
      .catch((err: unknown) => {
        if (active) setError(err instanceof Error ? err.message : "Failed to load schedule");
      });
    return () => {
      active = false;
    };
  }, [goalId]);

  if (error) return <p className="error">{error}</p>;
  if (!ledger) return <LoadingState label="Loading schedule…" />;

  const { summary } = ledger;

  return (
    <div className="ledger">
      <p className="muted">
        {summary.total_installments === null
          ? `${summary.paid_count} months on target`
          : `${summary.paid_count} of ${summary.total_installments} paid`}
        {" · "}
        {formatRupees(summary.paid_amount_paise)} paid · {summary.grams_paid} g
        {summary.next_due_date ? ` · next due ${summary.next_due_date}` : ""}
        {summary.overdue_count > 0 ? ` · ${summary.overdue_count} overdue` : ""}
        {summary.has_payment_processing ? " · payment confirming" : ""}
      </p>
      <table className="data-table">
        <thead>
          <tr>
            <th>#</th>
            <th>Due</th>
            <th>Status</th>
            <th>Amount</th>
            <th>Paid at (IST)</th>
            <th>Gold</th>
            <th>Receipt</th>
            <th>Payment ID</th>
          </tr>
        </thead>
        <tbody>
          {ledger.installments.map((row) => {
            const receipt = row.receipts[row.receipts.length - 1];
            return (
              <tr key={`${row.number}-${row.due_date}`}>
                <td>{row.number}</td>
                <td>{row.due_date}</td>
                <td>
                  <StatusBadge tone={installmentTone(row.status)}>
                    {row.status.replace(/_/g, " ")}
                    {row.days_overdue > 0 ? ` · ${row.days_overdue}d` : ""}
                  </StatusBadge>
                  {row.last_failure ? (
                    <div className="muted">
                      Last attempt failed {formatIst(row.last_failure.at)}
                      {row.last_failure.reason ? `: ${row.last_failure.reason}` : ""}
                    </div>
                  ) : null}
                </td>
                <td>
                  {row.amount_paid_paise > 0
                    ? formatRupees(row.amount_paid_paise)
                    : formatRupees(row.amount_due_paise)}
                </td>
                <td>{receipt ? formatIst(receipt.paid_at) : "—"}</td>
                <td>{receipt?.grams_credited ? `${receipt.grams_credited} g` : "—"}</td>
                <td>{receipt?.receipt_number ?? "—"}</td>
                <td>
                  {receipt
                    ? receipt.channel === "showroom"
                      ? "Showroom"
                      : receipt.provider_payment_id ?? "—"
                    : "—"}
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}
