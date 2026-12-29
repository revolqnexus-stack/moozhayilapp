# Progress

## Session 2026-12-03
- Phase 1 discovery done (findings.md).
- Phase 2 done: mobile advisor deleted (features/aura, aura_session model, aura_thinking_animation, navigation_drawer), router branch removed (4 branches), /aura* redirect → /home, home advisor card removed, AppIcons cleaned. API: modules/aura, aura_insight processor, aura queue/worker, /v1/aura route, tests (aura.integration + 2 phase9 tests), gold-rate deep link → /home, admin CMS route option removed. API tsc clean (after `prisma generate`; pre-existing stale client errors).
- Phase 4 done: login (brand panel, IndianPhoneField +91 chip/numeric/format/live validation, terms links), OTP (status line, OtpBoxField, SMS consent Android native + WebOTP, autosubmit, 30s resend, shake/clear, back arrow). Native: MainActivity.kt channels, play-services-auth-api-phone 18.0.2, location perms; iOS LocationChannel in AppDelegate.swift + Info.plist.
- Phase 5 done: Profile rebuilt (renders from session user, skeleton, error+Retry), addresses list/form, keepAlive shared provider + await refetch, API landmark/district/address_type/is_default + null-tolerant schema + migration + unit test (5 pass).
- Phase 6 done: Bag (ProductThumb, stepper via new PATCH /cart/items/:id, wishlist move, trash icon, PriceBreakdownCard, rate-lock countdown, sticky bar), Checkout rebuilt (steps, address+Change sheet+inline add, summary w/ HUID, breakdown, COD rules, PAN inline verify + server PAN_REQUIRED, payment cards, trust row, ETA, sticky Pay w/ reason), success screen.
- Build runner offline: `dart --packages=.dart_tool/package_config.json ~/.pub-cache/hosted/pub.dev/build_runner-2.15.0/bin/build_runner.dart build`
- Phase 3 (design system) mostly done: colors, typography, radii, spacing, iconography, haptics, PrimaryButton/Secondary/Ghost/Destructive, AppTextInput/InputField (AppInputStyle), StickyBottomBar, skeletons, ErrorState/EmptyState, ProductThumb, theme (light forced, Android values-night light, iOS UIUserInterfaceStyle Light), top bar (search · logo · wishlist count + bag), bottom nav 4 tabs (maroon icon+label+dot), shell without drawer.

## Tooling
- Analyzer: `HOME=$WS/.dart_home dart analyze lib test` (dart-sdk binary). Flutter test cannot run (flutter tool cache not writable).
- API typecheck: `node node_modules/typescript/bin/tsc -p tsconfig.json --noEmit`.
- Parallel tool calls: fs_write and execute in one batch are NOT ordered — sequence them.
