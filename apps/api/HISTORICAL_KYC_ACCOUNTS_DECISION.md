# Historical PAN-Only KYC Accounts - Security Decision Required

## Status: CLIENT DECISION REQUIRED BEFORE PRODUCTION DEPLOYMENT

## Background

Prior to this security fix, the application granted `enhanced_verified` status based solely on PAN verification without establishing identity ownership.

This fix prevents **future** PAN-only approvals but does not automatically revoke previously granted status.

## Security Exposure

Existing accounts approved via `pan_auto` or `pan_backfill` methods remain `enhanced_verified` without proof of identity ownership.

**Risk:** An account could have been created using someone else's valid PAN and name.

## Affected Accounts

Run this command to generate a CSV of all affected accounts:

```bash
npx tsx scripts/audit-pan-auto-approved.ts > historical-pan-only-$(date +%Y%m%d).csv
```

The CSV includes:
- User ID, phone, name
- KYC status and verification date
- Contribution count and total amount
- Order count and total amount
- Current gold balance
- Account creation date

**IMPORTANT:** This CSV contains PII and financial data. Handle securely, never commit to Git.

## Decision Options

### Option A: Mandatory Re-verification

**Action:**
- Contact all affected users
- Require Aadhaar verification within 30/60/90 days
- Downgrade to `in_progress` after grace period
- Block new contributions/redemptions for unverified accounts

**Pros:**
- Highest security
- Establishes proper identity ownership
- Aligns with new security standards

**Cons:**
- Customer friction
- Support burden
- Risk of losing inactive customers
- May require customer communication approval

**Implementation:**
1. Add `reVerificationRequired` flag to users table
2. Create customer communication campaign
3. Build grace-period enforcement
4. Create support workflow for exceptions

### Option B: Risk-Based Re-verification

**Action:**
- Segment users by financial exposure
- Require re-verification for:
  - High-value balances (>₹X)
  - Recent activity (contribution in last N days)
  - Redemption requests
- Grandfather low-risk inactive accounts

**Pros:**
- Balances security with UX
- Focuses effort on highest risk
- Reduces support burden

**Cons:**
- More complex to implement
- Requires risk threshold decisions
- Some exposure remains

**Implementation:**
1. Define risk thresholds with client
2. Add risk-based gates at contribution/redemption
3. Trigger re-verification on high-value actions
4. Build escalation workflow

### Option C: Grandfather with Future Enforcement

**Action:**
- Allow existing `enhanced_verified` to remain
- Apply new rules only to new users and new PAN submissions
- Monitor existing accounts for suspicious activity
- Require re-verification only on suspicious activity or redemption

**Pros:**
- Zero customer friction
- Simplest implementation
- No customer communication needed

**Cons:**
- Highest security risk
- Potential regulatory exposure
- Inconsistent verification standards
- May not satisfy compliance requirements

**Implementation:**
1. Document grandfathering decision in audit log
2. Add monitoring for suspicious patterns
3. Build exception handling for redemptions
4. Prepare re-verification flow for triggered cases

### Option D: Hybrid Approach (RECOMMENDED)

**Action:**
- **Immediate:** Flag all historical PAN-only accounts in database
- **For new activity:** Require re-verification before next contribution
- **For redemption:** Mandatory re-verification regardless of timing
- **For inactive accounts:** Grandfather until they return

**Pros:**
- Balances security and UX
- Reduces immediate customer impact
- Establishes ownership before financial risk events
- Clear security posture

**Cons:**
- Requires careful gate implementation
- Need clear customer messaging
- Some delayed verification

**Implementation:**
1. Add `panOnlyHistorical` boolean to kycDocument
2. Update contribution gate: allow current scheme but require Aadhaar for new
3. Update redemption gate: require Aadhaar unconditionally
4. Mobile UI: show banner prompting Aadhaar completion

## Compliance Considerations

**Questions for client's compliance adviser:**

1. What are Moozhayil's KYC obligations under PMLA for this product?
2. Is grandfathering permitted, or is re-verification mandatory?
3. What is the acceptable timeframe for re-verification?
4. What documentation is required for existing customer relationships?
5. Are there specific redemption/withdrawal thresholds that trigger enhanced KYC?

## Mobile App Changes Required

Regardless of option chosen, the mobile app needs updates:

**Current state:**
- PAN verification shows success
- User assumes they are "fully verified"
- No indication that additional steps are needed

**Required changes:**
- After PAN verification: "PAN validated. Complete Aadhaar verification for full access."
- KYC status badge: "PAN Verified" vs "Identity Verified"
- Clear call-to-action for Aadhaar verification
- For historical accounts: banner/prompt based on chosen option

## Decision Record

**Date:** _______________

**Decision made by:** _______________

**Option selected:** _______________

**Rationale:**
_________________________________
_________________________________
_________________________________

**Implementation timeline:** _______________

**Customer communication approved:** YES / NO

**Compliance reviewed:** YES / NO

**Risk acceptance documented:** YES / NO

**Assigned to:** _______________

**Review date:** _______________

---

## Related Documents

- Security audit report: `docs/security/kyc-audit-2026-11-30.md`
- Implementation checklist: `apps/api/IMPLEMENTATION_CHECKLIST.md`
- Historical account CSV: `historical-pan-only-YYYYMMDD.csv` (secure storage)
- Customer communication template: TBD
- Support workflow guide: TBD
