# Test Environment Setup

**Status:** ✅ READY

## Infrastructure

**PostgreSQL 15.20**
- Host: localhost:5432
- User: postgres
- Database: `moozhayil_test` (isolated from production)
- Status: ✅ Running via Homebrew
- Migrations: ✅ Applied (24 migrations)

**Redis 8.10.3**
- Host: localhost:6379
- Database: 1 (isolated namespace, production uses 0)
- Status: ✅ Running via Homebrew

## Configuration

Test environment variables are configured in `.env.test`:
- All secrets are test-only values (minimum 32 chars)
- PAN_HMAC_SECRET is different from PII_ENCRYPTION_SECRET
- All providers in mock mode (SMS, KYC, Payment, Firebase)
- Test OTP code: 123456
- Log level: warn (reduce noise during tests)

## Running Tests

```bash
# Set test environment
export NODE_ENV=test
export $(cat .env.test | grep -v '^#' | xargs)

# Run specific test suites
npm test kyc.pan_security.test.ts
npm test kyc.pan_concurrent.test.ts
npm test kyc.admin_bypass.test.ts
npm test kyc.pan.schema.test.ts

# Run all tests
npm test

# Run with coverage
npm test -- --coverage
```

## Resetting Test Database

```bash
# Drop and recreate
dropdb -h localhost -U postgres moozhayil_test
createdb -h localhost -U postgres moozhayil_test

# Reapply migrations
DATABASE_URL="postgresql://postgres:postgres@localhost:5432/moozhayil_test?schema=public" npx prisma migrate deploy

# Generate Prisma client
npx prisma generate
```

## Clearing Test Redis

```bash
# Clear test namespace (database 1)
redis-cli -n 1 FLUSHDB
```

## Security Notes

- ⚠️  Test database is isolated but on the same PostgreSQL instance
- ⚠️  Never use production credentials in .env.test
- ⚠️  Test secrets are intentionally weak - only use locally
- ⚠️  .env.test is git-ignored
- ⚠️  Test CSV outputs are git-ignored
