/**
 * POST /v1/internal/cron/:job  (job = daily | frequent)
 *
 * Called by cron-job.org with header `Authorization: Bearer <CRON_SECRET>`.
 * - 503 when CRON_SECRET is not configured (endpoint disabled)
 * - 401 on a missing/wrong secret (constant-time compare)
 * - 404 for unknown job names
 * - 409 when the same job is already running (overlap lock)
 * - 200 when every task succeeded, 500 when any task failed (so cron-job.org
 *   flags the run). Every run is written to audit_logs (action "cron_run").
 */
import { Router, type Request, type Response } from "express";
import Redis from "ioredis";
import { loadEnv } from "../../config/env";
import { writeAuditLog } from "../../utils/audit";
import { safeCompare } from "../../utils/crypto";
import { logger } from "../../utils/logger";
import { isScheduledJobName, runScheduledJob, type ScheduledJobName } from "./scheduled_jobs";

export const cronRouter = Router();

const LOCK_TTL_MS = 10 * 60 * 1000;
const localLocks = new Set<string>();
let redis: Redis | null | undefined;

function getRedis(): Redis | null {
  if (redis !== undefined) return redis;
  try {
    redis = new Redis(loadEnv().REDIS_URL, {
      lazyConnect: true,
      maxRetriesPerRequest: 1,
      enableOfflineQueue: false,
    });
    redis.on("error", () => {
      // Lock falls back to in-process when Redis is unavailable.
    });
  } catch {
    redis = null;
  }
  return redis;
}

async function acquireLock(job: string): Promise<() => Promise<void>> {
  const key = `cron_lock:${job}`;
  if (localLocks.has(key)) throw new Error("locked");
  localLocks.add(key);

  const client = getRedis();
  let redisHeld = false;
  if (client) {
    try {
      if (client.status === "wait") await client.connect();
      const ok = await client.set(key, String(Date.now()), "PX", LOCK_TTL_MS, "NX");
      if (ok !== "OK") {
        localLocks.delete(key);
        throw new Error("locked");
      }
      redisHeld = true;
    } catch (error) {
      if (error instanceof Error && error.message === "locked") throw error;
      // Redis unreachable: the in-process lock still prevents overlap here.
    }
  }

  return async () => {
    localLocks.delete(key);
    if (redisHeld && client) {
      await client.del(key).catch(() => undefined);
    }
  };
}

export function extractCronToken(req: Request): string | null {
  const header = req.header("authorization") ?? "";
  if (header.startsWith("Bearer ")) return header.slice(7).trim();
  const alt = req.header("x-cron-secret");
  return alt ? alt.trim() : null;
}

export function isCronAuthorized(token: string | null, secret: string | undefined): boolean {
  if (!secret || secret.length < 32 || !token) return false;
  return safeCompare(token, secret);
}

async function handle(req: Request, res: Response): Promise<void> {
  const env = loadEnv();
  if (!env.CRON_SECRET) {
    res.status(503).json({ error: { code: "CRON_DISABLED", message: "CRON_SECRET is not configured" } });
    return;
  }

  if (!isCronAuthorized(extractCronToken(req), env.CRON_SECRET)) {
    logger.warn("Rejected cron call", { path: req.path, ip: req.ip });
    res.status(401).json({ error: { code: "UNAUTHORIZED", message: "Invalid cron secret" } });
    return;
  }

  const jobParam = String(req.params.job ?? "");
  if (!isScheduledJobName(jobParam)) {
    res.status(404).json({ error: { code: "NOT_FOUND", message: "Unknown job" } });
    return;
  }
  const job: ScheduledJobName = jobParam;

  let release: (() => Promise<void>) | null = null;
  try {
    release = await acquireLock(job);
  } catch {
    res.status(409).json({ job, status: "skipped_locked" });
    return;
  }

  try {
    const report = await runScheduledJob(job);
    await writeAuditLog({
      actorType: "system",
      action: "cron_run",
      entityType: "scheduled_job",
      reason: report.status,
      after: report as unknown as Record<string, unknown>,
    }).catch((error: unknown) => {
      logger.error("Could not write cron run log", {
        error: error instanceof Error ? error.message : String(error),
      });
    });
    logger.info("Cron run finished", { job, status: report.status, duration_ms: report.duration_ms });
    res.status(report.status === "ok" ? 200 : 500).json(report);
  } finally {
    await release();
  }
}

cronRouter.post("/:job", (req, res, next) => {
  void handle(req, res).catch(next);
});
