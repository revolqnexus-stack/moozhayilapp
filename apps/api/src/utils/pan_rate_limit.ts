import Redis from "ioredis";
import { loadEnv } from "../config/env";
import { AppError } from "../middleware/error.middleware";
import { captureException } from "./monitoring";

const PAN_VERIFICATION_DAILY_LIMIT = 5;
const PAN_RATE_LIMIT_WINDOW_SECONDS = 24 * 60 * 60; // 24 hours

let redisClient: Redis | null | undefined;

function getRedis(): Redis | null {
  if (process.env.NODE_ENV === "test" || process.env.JEST_WORKER_ID) {
    return null;
  }

  if (redisClient !== undefined) {
    return redisClient;
  }

  try {
    const env = loadEnv();
    redisClient = new Redis(env.REDIS_URL, {
      lazyConnect: true,
      maxRetriesPerRequest: 1,
      enableOfflineQueue: false,
    });
    redisClient.on("error", () => {
      // Redis errors are handled in checkPanRateLimit
    });
    return redisClient;
  } catch {
    redisClient = null;
    return null;
  }
}

/**
 * Enforce a daily limit on PAN verification attempts per user.
 * Throws AppError if the user has exhausted their quota.
 * 
 * SECURITY: Fails CLOSED (rejects with 503) if Redis is unavailable.
 * PAN verification can burn paid API credits and expose identity information,
 * so we prefer temporary unavailability over unlimited attempts.
 */
export async function checkPanRateLimit(userId: string): Promise<void> {
  const client = getRedis();

  if (!client) {
    // Redis not configured (e.g., in tests): allow the request
    return;
  }

  const key = `pan_rate_limit:${userId}`;

  try {
    if (client.status === "wait") {
      await client.connect();
    }

    const count = await client.incr(key);

    if (count === 1) {
      await client.expire(key, PAN_RATE_LIMIT_WINDOW_SECONDS);
    }

    if (count > PAN_VERIFICATION_DAILY_LIMIT) {
      throw new AppError(
        429,
        "RATE_LIMITED",
        `You have reached the daily limit of ${PAN_VERIFICATION_DAILY_LIMIT} PAN verification attempts. Try again tomorrow.`,
      );
    }
  } catch (error) {
    // If this is already a rate-limit error, re-throw it
    if (error instanceof AppError) {
      throw error;
    }

    // Redis infrastructure error: fail closed for security
    captureException(error, {
      context: "pan_rate_limit",
      userId,
      message: "Redis unavailable during PAN rate limit check",
    });

    throw new AppError(
      503,
      "PROVIDER_UNAVAILABLE",
      "PAN verification is temporarily unavailable. Please try again in a few minutes.",
    );
  }
}

