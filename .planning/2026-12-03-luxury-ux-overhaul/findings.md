# Findings

## Stack
- Flutter app at apps/mobile (Riverpod 3 + riverpod_generator, freezed, go_router, dio, google_fonts bundled: Cormorant Garamond + Inter). API at apps/api (Express + Prisma). Admin at apps/admin.
- `flutter` CLI prints sandbox permission errors on cache write; may need to run without sandbox.

## AI Advisor ("Aura" advisor) footprint — NOTE "Aura Plan" is a SAVINGS SCHEME and must stay
- Mobile: lib/features/aura/** , core/models/aura_session.*, core/animations/aura_thinking_animation.dart, AppMotion.auraThinking, AppTypography.auraVoice (italic, also used in luxury_success, my_gold_screen, shop_product_grid), routes AppRoutes.aura*, router branch 3, bottom tab "AI Advisor", drawer entry, home_screen.dart:126 banner -> AppRoutes.aura, dev gallery entries, test/components/app_shell_test.dart uses auraInsightProvider.
- API: src/modules/aura/* (rule-based, no LLM SDK), app.ts `/v1/aura`, jobs/processors/aura_insight.processor.ts, jobs/queues.ts aura queue/worker, gold_rate_alert deepLink "/aura/gold-insights", notification template aura_suggestion, tests/aura.integration.test.ts. Prisma AuraSession/AuraMessage tables (do NOT drop - destructive; report).
- No AI SDK deps in api/package.json or pubspec.

## Design tokens (lib/core/constants)
- textMuted 0xFF9A9189 on paper ≈ 3:1 → fails AA. textSecondary 0x635C54 OK. AppIconography.navUtility 0xABA49C too faint.
- PrimaryButton bg = ink (black) not maroon; loading hides label; disabled = disabledBg.
- Radii: many values (card 16, button 12, chip 20, field 10...). Spec: one value 12.
- Inputs: AppTextInput border gold 12% alpha 0.5px (invisible), label slateMist(=textMuted). InputField radius 8.

## Nav
- navigation_shell.dart: drawer + AppTopBar.main(onMenuPressed). bottom_tab_bar.dart: 5 tabs + gold line indicator.
- top bar wishlist: _DreamVaultIconButton with AnimatedPulseDot (the unexplained dot) → replace with count badge.

## Auth
- auth_screen: placeholder '9876543210', keyboardType phone, copy "Elegance meets mastery".
- otp_screen: "We sent an SMS" shown always + "Sending your code…" when sending; masked phone; resend label shows "Send a new code" when countdown 0 (OK) but text button shown always; OtpDotField circles with bullets.
- "Copied to clipboard" not in app code — it's the Android system toast (Android 13+) when user taps "Copy code" in Messages. Fix = SMS auto-read so no copy needed.

## Environment constraints (IMPORTANT)
- Sandbox: no network, ~/.pub-cache read-only, `flutter` CLI fails. Analyzer works via:
  `HOME=/Users/ajmal/moozh/moozhayilapp/.dart_home /opt/homebrew/share/flutter/bin/cache/dart-sdk/bin/dart analyze lib`
- => cannot add new pub packages (no geolocator/flutter_map/sms packages cached). Use platform channels (Kotlin/Swift) + dio HTTP + OSM tiles via CachedNetworkImage.
- Baseline analyzer: 2 infos only.

## Addresses bug root cause
- Mobile sends `label: null`, `line2: null`; API zod `.optional()` rejects null → 400. Phone placeholder '+91…' and server requires +91 format; 10-digit input → 400. Form looked "saved"? Error only in snackbar. Fix: omit nulls, normalize phone, API accept nullish, add landmark/district/address_type/is_default.
- API create only accepts serviceable pincodes (ServiceablePincode table).

## Cart
- API cart quantity schema max(1); orders allow 5. No PATCH quantity route. Price DTO lacks stone_value; product DTO lacks hallmark_number in list mapper. No size/length field in Product schema.

## Schemes
- status label "On Track" for active from API GOAL_STATUS_LABELS/AURA_STATUS_LABELS. GoalCard + GoalDetailHero use ring AND bar. Junk names are user DB rows (admin SchemeEnrollPanel default `${scheme} — Customer`).

## Store locator
- Empty DB → "No stores found" on open; duplicate search icon (prefixIcon + IconButton). ShowroomContact constants exist (placeholder phone).

## Profile
- profile_screen nests auth.when → profile.when → kyc.when; loading = a single 64px shimmer centered (looks blank); KYC failure blocks whole screen.
