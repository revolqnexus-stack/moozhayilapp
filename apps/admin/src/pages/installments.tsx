import { Fragment, useCallback, useEffect, useState } from "react";
import { Link } from "react-router-dom";
import {
  fetchInstallmentsOverview,
  formatIst,
  type InstallmentsOverview,
} from "../api/installments";
import { Button } from "../components/Button";
import { EmptyState } from "../components/EmptyState";
import { GoalLedgerTable } from "../components/GoalLedgerTable";
import { LoadingState } from "../components/LoadingState";
import { PageHeader } from "../components/PageHeader";
import { Panel } from "../components/Panel";
import { StatusBadge } from "../components/StatusBadge";

const REMINDER_LABELS: Record<string, string> = {
  due_soon: "Due soon",
  due_today: "Due today",
  overdue_2d: "Overdue (2d)",
  overdue_7d: "Overdue (7d)",
  nidhi_month_start: "Nidhi · month start",
  nidhi_month_end: "Nidhi · month end",
};

export function InstallmentsPage() {
  const [data, setData] = useState<InstallmentsOverview | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [openGoalId, setOpenGoalId] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setData(await fetchInstallmentsOverview());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load installments");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  const lastRun = data?.cron_runs[0];

  return (
    <div className="page">
      <PageHeader
        eyebrow="Operations"
        title="Installments"
        subtitle={`Overdue accounts, failed payments, reminders and scheduler runs. Dates are IST${data ? ` (today ${data.ist_today})` : ""}.`}
      />

      {loading ? <LoadingState label="Loading installments…" /> : null}
      {error ? <p className="error">{error}</p> : null}

      {!loading && !error && data ? (
        <>
          <Panel title="Scheduler">
            {lastRun ? (
              <p>
                Last run {formatIst(lastRun.at)} · {lastRun.result?.job ?? "job"} ·{" "}
                <StatusBadge tone={lastRun.status === "ok" ? "success" : "error"}>
                  {lastRun.status ?? "unknown"}
                </StatusBadge>
              </p>
            ) : (
              <p className="error">
                No scheduler runs recorded. Reminders and overdue checks are not running. Set up
                cron-job.org (see deployment notes).
              </p>
            )}
            <Button type="button" variant="secondary" onClick={() => void load()}>
              Refresh
            </Button>
          </Panel>

          {data.orphan_payments.length > 0 ? (
            <Panel title={`Payments needing reconciliation (${data.orphan_payments.length})`}>
              <p className="error">
                Money was captured on a payment order that no longer backs an installment. Check
                Razorpay and credit or refund manually.
              </p>
              <table className="data-table">
                <thead>
                  <tr>
                    <th>When</th>
                    <th>Detail</th>
                  </tr>
                </thead>
                <tbody>
                  {data.orphan_payments.map((row) => (
                    <tr key={row.id}>
                      <td>{formatIst(row.at)}</td>
                      <td>
                        <code>{JSON.stringify(row.detail)}</code>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </Panel>
          ) : null}

          <Panel title={`Overdue accounts (${data.overdue.length})`}>
            {data.overdue.length === 0 ? (
              <EmptyState title="Nothing overdue" description="Every active plan is up to date." />
            ) : (
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Customer</th>
                    <th>Phone</th>
                    <th>Plan</th>
                    <th>Due</th>
                    <th>Overdue</th>
                    <th>Amount</th>
                    <th>Status</th>
                    <th />
                  </tr>
                </thead>
                <tbody>
                  {data.overdue.map((row) => (
                    <Fragment key={row.goal_id}>
                      <tr>
                        <td>
                          <Link to={`/users/${row.customer.id}`}>{row.customer.name ?? "Member"}</Link>
                        </td>
                        <td>{row.customer.phone}</td>
                        <td>
                          {row.goal_name} · {row.scheme_type.replace(/_/g, " ")}
                        </td>
                        <td>{row.due_date}</td>
                        <td>
                          <StatusBadge tone={row.days_overdue > 30 ? "error" : "warning"}>
                            {row.days_overdue} days
                          </StatusBadge>
                        </td>
                        <td>{row.amount_display}</td>
                        <td>{row.status.replace(/_/g, " ")}</td>
                        <td>
                          <Button
                            type="button"
                            variant="secondary"
                            onClick={() => setOpenGoalId(openGoalId === row.goal_id ? null : row.goal_id)}
                          >
                            {openGoalId === row.goal_id ? "Hide schedule" : "Schedule"}
                          </Button>
                        </td>
                      </tr>
                      {openGoalId === row.goal_id ? (
                        <tr>
                          <td colSpan={8}>
                            <GoalLedgerTable goalId={row.goal_id} />
                          </td>
                        </tr>
                      ) : null}
                    </Fragment>
                  ))}
                </tbody>
              </table>
            )}
          </Panel>

          <Panel title={`Failed payments (${data.failed_payments.length})`}>
            {data.failed_payments.length === 0 ? (
              <EmptyState title="No failed payments" description="Failed in-app payment attempts appear here." />
            ) : (
              <table className="data-table">
                <thead>
                  <tr>
                    <th>When (IST)</th>
                    <th>Customer</th>
                    <th>Plan</th>
                    <th>Amount</th>
                    <th>Reason</th>
                    <th>Razorpay order</th>
                  </tr>
                </thead>
                <tbody>
                  {data.failed_payments.map((row) => (
                    <tr key={row.contribution_id}>
                      <td>{formatIst(row.failed_at)}</td>
                      <td>
                        <Link to={`/users/${row.customer.id}`}>{row.customer.name ?? "Member"}</Link>
                        <div className="muted">{row.customer.phone}</div>
                      </td>
                      <td>{row.goal.name}</td>
                      <td>{row.amount_display}</td>
                      <td>{row.reason ?? "—"}</td>
                      <td>{row.provider_order_id ?? "—"}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </Panel>

          <Panel title="Reminder history (latest 100)">
            {data.reminders.length === 0 ? (
              <EmptyState title="No reminders yet" description="Installment reminders appear here once the scheduler runs." />
            ) : (
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Created (IST)</th>
                    <th>Customer</th>
                    <th>Kind</th>
                    <th>Message</th>
                    <th>Push</th>
                  </tr>
                </thead>
                <tbody>
                  {data.reminders.map((row) => (
                    <tr key={row.id}>
                      <td>{formatIst(row.created_at)}</td>
                      <td>
                        <Link to={`/users/${row.customer.id}`}>{row.customer.name ?? "Member"}</Link>
                      </td>
                      <td>{row.kind ? REMINDER_LABELS[row.kind] ?? row.kind : "—"}</td>
                      <td>
                        <strong>{row.title}</strong>
                        <div className="muted">{row.body}</div>
                      </td>
                      <td>
                        <StatusBadge tone={row.sent ? "success" : "pending"}>
                          {row.sent ? `Sent ${formatIst(row.sent_at)}` : "Pending"}
                        </StatusBadge>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </Panel>

          <Panel title="Scheduler runs (latest 30)">
            {data.cron_runs.length === 0 ? (
              <EmptyState title="No runs yet" description="Each cron-job.org call is logged here." />
            ) : (
              <table className="data-table">
                <thead>
                  <tr>
                    <th>When (IST)</th>
                    <th>Job</th>
                    <th>Status</th>
                    <th>Duration</th>
                    <th>Tasks</th>
                  </tr>
                </thead>
                <tbody>
                  {data.cron_runs.map((run) => (
                    <tr key={run.id}>
                      <td>{formatIst(run.at)}</td>
                      <td>{run.result?.job ?? "—"}</td>
                      <td>
                        <StatusBadge tone={run.status === "ok" ? "success" : "error"}>
                          {run.status ?? "unknown"}
                        </StatusBadge>
                      </td>
                      <td>{run.result?.duration_ms != null ? `${run.result.duration_ms} ms` : "—"}</td>
                      <td>
                        {(run.result?.tasks ?? []).map((task) => (
                          <div key={task.name} className={task.ok ? "muted" : "error"}>
                            {task.name}: {task.ok ? JSON.stringify(task.result) : task.error}
                          </div>
                        ))}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </Panel>
        </>
      ) : null}
    </div>
  );
}
