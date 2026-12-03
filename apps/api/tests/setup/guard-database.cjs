/**
 * Safety guard: the integration tests delete every row in users, products,
 * banners and more. They must never touch a real database.
 *
 * dotenv does not override variables already exported in the shell, so a
 * terminal with `export DATABASE_URL=<neon prod>` would otherwise point the
 * whole suite at production. This runs before every test file and aborts
 * unless DATABASE_URL is a local database.
 */
const LOCAL_HOSTS = new Set(["localhost", "127.0.0.1", "::1", "postgres"]);

function hostOf(url) {
  try {
    return new URL(url).hostname;
  } catch {
    return null;
  }
}

require("dotenv").config({ path: ".env.test" });

const url = process.env.DATABASE_URL || "";
const host = hostOf(url);

if (!host || !LOCAL_HOSTS.has(host)) {
  throw new Error(
    `Refusing to run tests: DATABASE_URL points at "${host ?? "an invalid URL"}". ` +
      "Tests wipe tables and may only run against a local database " +
      "(localhost / CI postgres service). Run `unset DATABASE_URL` and retry.",
  );
}
