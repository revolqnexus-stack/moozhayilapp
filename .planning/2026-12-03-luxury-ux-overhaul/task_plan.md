# Task Plan: Moozhayil luxury UX overhaul (Flutter app apps/mobile)

## Goal
Implement every item of the user's 11-section spec (0 Remove Aura advisor ... 10 QA) in apps/mobile (+ API seed cleanup), leaving analyzer clean, and list changed files + incomplete items.

## Next Step
Delivered; awaiting device QA by user.

## Current Phase
Done

## Phases

### Phase 1: Requirements & Discovery
- [ ] Map Aura advisor footprint
- [ ] Map design tokens, buttons, inputs, nav
- [ ] Map auth/otp, profile, addresses, cart, checkout, schemes, store
- **Status:** complete

### Phase 2: Remove AI advisor (spec 0) + header/nav
- **Status:** complete

### Phase 3: Design system (spec 1)
- **Status:** complete

### Phase 4: Login + OTP (spec 2,3)
- **Status:** complete

### Phase 5: Profile + Addresses (spec 4,5)
- **Status:** complete

### Phase 6: Bag + Checkout (spec 6,7)
- **Status:** complete

### Phase 7: Schemes + Store locator + QA (spec 8,9,10)
- **Status:** complete

### Phase 8: Verification & Delivery
- **Status:** complete

## Decisions Made
| Decision | Rationale |
|----------|-----------|
| Keep "Aura Plan" scheme; remove only Aura advisor | Aura Plan is a savings scheme named in spec ("Aura Plan · Dec 2026") |
| Remove API /v1/aura module + insight queue; keep Prisma tables | Dropping tables is destructive; report to user |
| No new pub packages (offline). Native channels for SMS consent + GPS/geocode; OSM tile map via CachedNetworkImage; India Post via dio | Sandbox has no network/pub cache write |
| Addresses: additive nullable columns landmark, district, address_type + is_default handling | Spec fields; reversible migration |
| COD: disabled ≥ ₹2L with legal note (server already caps COD at ₹25k; keep, show that note too) | Spec compliance + existing rule |
| PAN > ₹2L: reuse /kyc/pan/verify inline; server enforces panVerified in orders.service | Real compliance, reuse existing flow |
| Cart quantity: new PATCH /cart/items/:productId (1..5, ≤ stock) | Stepper requested; orders already allow 5 |

## Errors Encountered
| Error | Resolution |
|-------|------------|
