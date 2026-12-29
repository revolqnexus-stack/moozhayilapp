# Task Plan: Launch fixes (store submission in 3 days)

## Goal
Fix every issue from the 2026-12-29 design/UX audit (4 area reports) plus the earlier login/server items, remove Aadhaar from KYC, leave analyzer + API typecheck clean.

## Next Step
User: device QA on Android + iOS, set Render env vars, commit, build.

## Current Phase
Done

## Decisions Made
| Decision | Rationale |
|----------|-----------|
| KYC = PAN + nominee only. Aadhaar removed from app. | User: "no aadhar remove that" |
| Products without photos show the neutral ProductImagePlaceholder | Stock photos misrepresent the piece; user did not pick, safest default |
| Keep Cormorant + Inter + Lucide brand system | Existing system is coherent; swapping 3 days before launch is high risk |
| Heavy weights (w600+) -> w500 everywhere (done by orchestrator) | Only Inter 300/400/500 bundled; runtime font fetching off |
| Account deletion uses existing DELETE /v1/user/me | Endpoint already exists server-side |
| Signed-out gold rate uses existing public GET /v1/gold-rate | Endpoint already public |
| Review login via env REVIEW_PHONE + REVIEW_OTP, off unless set | Store reviewers cannot receive SMS |
| Workers own disjoint files; no worker runs build_runner; orchestrator runs it once | Avoid clobbering and generated-file races |

## Phases

### Phase 1: Prework
- Login storage fix (storage_service, api_service), font weights, endpoint discovery
- **Status:** complete

### Phase 2: Parallel fixes (A api, B core/auth/onboarding, C browse, D money, E account/KYC)
- **Status:** complete

### Phase 3: Integrate
- build_runner, analyzer, API tsc + unit tests, diff review, fix cross-area issues
- **Status:** complete

### Phase 4: Report
- Summary, user actions (Render plan, legal hosting, store review notes, device QA)
- **Status:** complete

## Errors Encountered
| Error | Attempt | Resolution |
|-------|---------|------------|
| flutter CLI cannot write cache in sandbox | 1 | Use dart-sdk binary with HOME=.dart_home |
| BSD sed has no \b | 1 | Used perl -pi |
