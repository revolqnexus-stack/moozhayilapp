/** @type {import('jest').Config} */
module.exports = {
  preset: "ts-jest",
  testEnvironment: "node",
  roots: ["<rootDir>/tests"],
  clearMocks: true,
  testMatch: ["**/*.test.ts"],
  // Abort before any test runs if DATABASE_URL is not a local database.
  setupFiles: ["<rootDir>/tests/setup/guard-database.cjs"],
};
