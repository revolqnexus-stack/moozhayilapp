# 🚀 Quick Start: Launch to App Stores

## What's Done ✅

1. **Backend Security** - KYC fixes deployed to production ✅
2. **Delete Account API** - `DELETE /api/users/me` endpoint added ✅
3. **Privacy Policy** - Complete policy document created ✅
4. **Android Keystore** - Release signing configured ✅
5. **Store Guide** - Comprehensive checklist created ✅

## What You Need To Do Next (In Order)

### 1️⃣ Push Code (When Network Available)
```bash
cd /Users/ajmal/moozh/moozhayilapp
git push origin main
# (Code is already committed locally)
```
Wait for Render to auto-deploy (2-3 minutes)

### 2️⃣ Host Privacy Policy (REQUIRED - 10 min)
**Option A** - Add to your website:
- Upload `PRIVACY_POLICY.md` to https://moozhayil.com/privacy

**Option B** - Quick GitHub Pages:
```bash
cd /Users/ajmal/moozh/moozhayilapp
mkdir -p docs
cp PRIVACY_POLICY.md docs/privacy.md
git add docs/
git commit -m "Add privacy policy"
git push
```
Then: GitHub repo → Settings → Pages → Source: docs folder
URL will be: `https://[username].github.io/moozhayilapp/privacy`

### 3️⃣ Add Delete Account UI in Flutter (30 min)
See `STORE_SUBMISSION_GUIDE.md` section 3 for complete code.

Quick steps:
1. Create `lib/features/profile/delete_account_screen.dart`
2. Add navigation from Settings/Profile screen
3. Implement API call to `DELETE /api/users/me`
4. Test on device

### 4️⃣ Take Screenshots (20 min)
You need 2-8 screenshots showing:
1. Home/Dashboard
2. Gold purchase
3. KYC verification
4. Transaction history
5. Savings goals

```bash
# Run app
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter run

# Navigate through app and take screenshots
# Pull from device:
adb shell screencap -p /sdcard/screenshot1.png
adb pull /sdcard/screenshot1.png ~/Desktop/play-store-screenshots/
```

### 5️⃣ Check/Generate App Icons (15 min)
```bash
# Check if icons exist:
ls -la /Users/ajmal/moozh/moozhayilapp/apps/mobile/android/app/src/main/res/mipmap-*/

# If missing, use flutter_launcher_icons (see STORE_SUBMISSION_GUIDE.md section 4)
```

### 6️⃣ Build Release (5 min)
```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter clean
flutter pub get

# Build AAB for Play Store
flutter build appbundle --release

# Build APK for testing
flutter build apk --release
```

### 7️⃣ Test Release Build (15 min)
```bash
adb install build/app/outputs/flutter-apk/app-release.apk

# Test these flows:
# ✓ Sign up / Login
# ✓ KYC verification  
# ✓ Buy gold
# ✓ Delete account
```

### 8️⃣ Google Play Console Setup (30 min)
1. Go to https://play.google.com/console/signup
2. Pay $25 registration fee (one-time)
3. Create new app
4. Fill in store listing:
   - Title: `Moozhayil - Gold Savings & Investment`
   - Short description (see STORE_SUBMISSION_GUIDE.md)
   - Upload screenshots
   - Add privacy policy URL
5. Upload `app-release.aab`
6. Fill Data Safety form (see guide)
7. Submit for review

### 9️⃣ iOS (If You Have Apple Developer Account)
- Requires $99/year Apple Developer membership
- See STORE_SUBMISSION_GUIDE.md iOS section

## Total Time Estimate
- **If you have everything**: 2-3 hours
- **Review time**: 1-7 days (Google), 1-3 days (Apple)

## Files Reference

| File | Purpose |
|------|---------|
| `STORE_SUBMISSION_GUIDE.md` | Complete detailed guide |
| `PRIVACY_POLICY.md` | Privacy policy content |
| `android/moozhayil-release.jks` | Keystore (password: moozhayil2024) |
| `android/key.properties` | Signing config |

## Need Help?

1. Read `STORE_SUBMISSION_GUIDE.md` for detailed instructions
2. Check Flutter docs: https://docs.flutter.dev/deployment/android
3. Play Console help: https://support.google.com/googleplay/android-developer

## Store Listing Copy (Ready to Use)

**Title**: Moozhayil - Gold Savings & Investment

**Short**: Save and invest in 24K gold. Start with as little as ₹100.

**Category**: Finance

**Contact Email**: support@moozhayil.com

(Full description in STORE_SUBMISSION_GUIDE.md)

---

**Current Status**: Backend ready ✅ | Flutter UI needs delete account screen | Store setup needed

**Next Action**: Push code → Host privacy policy → Build UI → Take screenshots → Submit!
