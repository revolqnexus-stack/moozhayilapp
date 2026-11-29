import express from "express";
import request from "supertest";

const runScheduledJob = jest.fn();
const writeAuditLog = jest.fn();

jest.mock("../src/modules/scheduler/scheduled_jobs", () => ({
  isScheduledJobName: (value: string) => value === "daily" || value === "frequent",
  runScheduledJob: (...args: unknown[]) => runScheduledJob(...args),
}));
jest.mock("../src/utils/audit", () => ({
  writeAuditLog: (...args: unknown[]) => writeAuditLog(...args),
}));
jest.mock("ioredis", () =>
  jest.fn().mockImplementation(() => ({
    status: "ready",
    on: jest.fn(),
    connect: jest.fn(),
    set: jest.fn().mockResolvedValue("OK"),
    del: jest.fn().mockResolvedValue(1),
  })),
);

import { cronRouter, isCronAuthorized } from "../src/modules/scheduler/cron.routes";

const SECRET = "c".repeat(48);

function app() {
  const server = express();
  server.use(express.json());
  server.use("/v1/internal/cron", cronRouter);
  return server;
}

describe("cron endpoint", () => {
  const original = { ...process.env };

  beforeEach(() => {
    process.env = {
      ...original,
      NODE_ENV: "test",
      DATABASE_URL: "postgresql://postgres:postgres@localhost:5432/moozhayil",
      REDIS_URL: "redis://localhost:6379",
      CRON_SECRET: SECRET,
    };
    runScheduledJob.mockReset();
    writeAuditLog.mockReset().mockResolvedValue(undefined);
  });

  afterAll(() => {
    process.env = original;
  });

  it("rejects missing and wrong secrets without running anything", async () => {
    const none = await request(app()).post("/v1/internal/cron/daily");
    const wrong = await request(app())
      .post("/v1/internal/cron/daily")
      .set("Authorization", `Bearer ${"x".repeat(48)}`);
    expect(none.status).toBe(401);
    expect(wrong.status).toBe(401);
    expect(runScheduledJob).not.toHaveBeenCalled();
  });

  it("is disabled when CRON_SECRET is not set", async () => {
    delete process.env.CRON_SECRET;
    const response = await request(app())
      .post("/v1/internal/cron/daily")
      .set("Authorization", `Bearer ${SECRET}`);
    expect(response.status).toBe(503);
  });

  it("404s unknown jobs", async () => {
    const response = await request(app())
      .post("/v1/internal/cron/autopay")
      .set("Authorization", `Bearer ${SECRET}`);
    expect(response.status).toBe(404);
  });

  it("runs the job, logs the run, and returns 200 when every task succeeded", async () => {
    runScheduledJob.mockResolvedValue({ job: "daily", status: "ok", started_at: "", duration_ms: 1, tasks: [] });
    const response = await request(app())
      .post("/v1/internal/cron/daily")
      .set("Authorization", `Bearer ${SECRET}`);
    expect(response.status).toBe(200);
    expect(runScheduledJob).toHaveBeenCalledWith("daily");
    expect(writeAuditLog).toHaveBeenCalledWith(
      expect.objectContaining({ action: "cron_run", entityType: "scheduled_job", reason: "ok" }),
    );
  });

  it("returns 500 when a task failed so cron-job.org flags it", async () => {
    runScheduledJob.mockResolvedValue({ job: "frequent", status: "partial", started_at: "", duration_ms: 1, tasks: [] });
    const response = await request(app())
      .post("/v1/internal/cron/frequent")
      .set("X-Cron-Secret", SECRET);
    expect(response.status).toBe(500);
  });

  it("refuses short secrets even when they match", () => {
    expect(isCronAuthorized("short", "short")).toBe(false);
    expect(isCronAuthorized(SECRET, SECRET)).toBe(true);
    expect(isCronAuthorized(null, SECRET)).toBe(false);
  });
});
