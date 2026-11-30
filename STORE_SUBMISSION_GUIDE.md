# App Store Submission Guide - Moozhayil

## ✅ Completed Tasks

- [x] Android keystore generated (`moozhayil-release.jks`)
- [x] key.properties configured for release signing
- [x] Package name verified: `com.moozhayil.moozhayil`
- [x] Privacy Policy created
- [x] Delete Account API endpoint added (`DELETE /api/users/me`)
- [x] KYC security fixes deployed to production
- [x] Backend running on Render with database migrations complete

## 📋 Remaining Tasks for Google Play Store

### 1. Privacy Policy Hosting (REQUIRED)
You MUST host the privacy policy on a publicly accessible URL before submission.

**Option A: Static hosting on moozhayil.com**
```bash
# Add PRIVACY_POLICY.md to your website and serve at:
# https://moozhayil.com/privacy
```

**Option B: GitHub Pages (quick solution)**
```bash
cd /Users/ajmal/moozh/moozhayilapp
# Create a simple HTML version
mkdir -p docs
cp PRIVACY_POLICY.md docs/privacy.md
# Then enable GitHub Pages in repo settings → Pages → Source: docs folder
# URL will be: https://[your-username].github.io/moozhayilapp/privacy
```

### 2. Update Privacy Policy URL in App
Add the hosted URL to your Flutter app:
```dart
// lib/config/constants.dart (or wherever you store constants)
const String privacyPolicyUrl = 'https://moozhayil.com/privacy';
```

### 3. Add Delete Account UI in Flutter
Create a delete account screen in the profile/settings section:

```dart
// lib/features/profile/delete_account_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _confirmDelete = false;

  Future<void> _deleteAccount() async {
    try {
      // Call DELETE /api/users/me
      final response = await ref.read(apiClientProvider).delete('/users/me');
      
      if (response.statusCode == 200) {
        // Clear local storage and navigate to login
        await ref.read(authProvider.notifier).logout();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Delete Account'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delete Your Account',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'This action is permanent and cannot be undone. '
              'You must redeem all gold holdings before deleting your account.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            const Text(
              'What will be deleted:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text('• Your profile and account information'),
            const Text('• Transaction history'),
            const Text('• Savings goals'),
            const Text('• Device registrations'),
            const SizedBox(height: 16),
            const Text(
              'What will be retained (as required by law):',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text('• KYC documents (retained for 7 years)'),
            const Text('• Financial records (retained for 7 years)'),
            const SizedBox(height: 32),
            CheckboxListTile(
              value: _confirmDelete,
              onChanged: (value) {
                setState(() {
                  _confirmDelete = value ?? false;
                });
              },
              title: const Text(
                'I understand this action is permanent and cannot be undone',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _confirmDelete ? _deleteAccount : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Delete My Account',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

### 4. App Icons & Branding

**Current Status**: Check if you have launcher icons
```bash
ls -la /Users/ajmal/moozh/moozhayilapp/apps/mobile/android/app/src/main/res/mipmap-*/
```

If you need to generate icons, use this tool:
1. Create a 1024x1024 PNG icon
2. Use https://www.appicon.co/ or flutter_launcher_icons package
3. For flutter_launcher_icons:
```yaml
# Add to pubspec.yaml
dev_dependencies:
  flutter_launcher_icons: ^0.13.1

flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/images/app_icon.png"
  min_sdk_android: 21
```

Then run:
```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter pub get
flutter pub run flutter_launcher_icons
```

### 5. Screenshots for Google Play (REQUIRED)

You need:
- **Phone screenshots**: 2-8 screenshots (minimum 320dp on shortest side)
- **7-inch tablet screenshots**: 2-8 screenshots (optional but recommended)
- **10-inch tablet screenshots**: 2-8 screenshots (optional)

Recommended screenshots to take:
1. Home screen / Dashboard
2. Gold purchase flow
3. KYC verification screen
4. Transaction history
5. Savings goals
6. Profile/settings

**How to take screenshots:**
```bash
# Start Android emulator or connect device
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter run

# Take screenshots in app, then pull them:
adb shell screencap -p /sdcard/screenshot1.png
adb pull /sdcard/screenshot1.png ~/Desktop/
```

### 6. Store Listing Content

**App Title** (max 50 characters):
```
Moozhayil - Gold Savings & Investment
```

**Short Description** (max 80 characters):
```
Save and invest in 24K gold. Start with as little as ₹100.
```

**Full Description** (max 4000 characters):
```
Moozhayil Gold & Diamonds brings you a trusted way to save and invest in pure 24-karat gold, right from your phone.

🌟 KEY FEATURES

✓ Start Small, Dream Big
Begin your gold savings journey with just ₹100. No minimum purchase limits.

✓ 100% Pure Gold
All gold is 24K (99.9% pure) and stored securely in our insured vaults.

✓ Flexible Investment
Buy gold in grams or rupees. Set up automated savings plans.

✓ Create Savings Goals
Save for weddings, festivals, or long-term wealth. Track your progress effortlessly.

✓ Easy Redemption
Redeem your gold as physical jewelry or sell back at live market rates.

✓ Live Gold Rates
Real-time gold prices updated throughout the day.

✓ Secure & Verified
Complete KYC verification. Bank-grade security with encryption.

✓ Trusted Heritage
Backed by Moozhayil Gold & Diamonds, your trusted jewelry partner.

📱 HOW IT WORKS

1. Sign up with your mobile number
2. Complete quick KYC verification (PAN & Aadhaar)
3. Add funds to your wallet
4. Buy gold at live market rates
5. Track your holdings and savings goals
6. Redeem as jewelry or sell back anytime

💎 WHY INVEST IN GOLD?

Gold has been a trusted store of value for generations. With Moozhayil, you get:
- Hedge against inflation
- Portfolio diversification
- Cultural significance for Indian families
- Liquidity when you need it

🔒 SECURITY & COMPLIANCE

- RBI-compliant KYC verification
- 256-bit encryption for all data
- Secure payment gateway (Razorpay)
- Fully insured gold storage
- Regulatory-grade financial controls

Download Moozhayil today and start building wealth with gold!

For support: support@moozhayil.com
Privacy Policy: https://moozhayil.com/privacy
Terms of Service: https://moozhayil.com/terms
```

**Category**: Finance

**Content Rating**: Rated for 12+ (requires date of birth verification, financial transactions)

**Contact Details**:
- Email: support@moozhayil.com
- Website: https://moozhayil.com
- Phone: [Add your support phone number]
- Address: [Add your business address]

### 7. Build Release APK/AAB

```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile

# Clean build
flutter clean
flutter pub get

# Build Android App Bundle (REQUIRED for Play Store)
flutter build appbundle --release

# Build APK (for testing)
flutter build apk --release

# Output locations:
# AAB: build/app/outputs/bundle/release/app-release.aab
# APK: build/app/outputs/flutter-apk/app-release.apk
```

### 8. Test Release Build

```bash
# Install the release APK on a device/emulator
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
adb install build/app/outputs/flutter-apk/app-release.apk

# Test critical flows:
# - Sign up / Login
# - KYC verification
# - Buy gold
# - View transactions
# - Delete account
```

### 9. Google Play Console Setup

1. Go to https://play.google.com/console/signup
2. Pay the one-time $25 registration fee
3. Create a new app
4. Fill in store listing (title, description, screenshots)
5. Upload privacy policy URL
6. Set up content rating questionnaire
7. Set up pricing & distribution (select India)
8. Upload the AAB file (from step 7)
9. Create a release (Internal testing → Closed testing → Production)

### 10. Data Safety Form (REQUIRED)

Google requires a Data Safety form. Here's what to declare:

**Data collected:**
- Personal info: Name, Email, Phone, Address, Date of Birth
- Financial info: Bank account, Payment history, Transaction history
- Identities: PAN card, Aadhaar (optional), Government IDs
- Photos: Selfie for KYC verification

**Data usage:**
- App functionality
- Fraud prevention, security, and compliance
- Account management

**Data sharing:**
- Shared with KYC service providers (StampMitra)
- Shared with payment processors (Razorpay)
- Not sold to third parties

**Security practices:**
- Data encrypted in transit (TLS)
- Data encrypted at rest (AES-256)
- Users can request deletion

## 📱 iOS App Store Submission

### Prerequisites
1. **Apple Developer Account** ($99/year)
   - Enroll at https://developer.apple.com/programs/
   
2. **iOS Code Signing Setup**
```bash
# After enrolling, create:
# - App ID: com.moozhayil.moozhayil
# - Distribution Certificate
# - Provisioning Profile

# In Xcode:
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
open ios/Runner.xcworkspace

# Set Team, Bundle ID, and signing certificates in Xcode
```

3. **Build iOS Release**
```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter build ipa --release
# Output: build/ios/ipa/moozhayil.ipa
```

4. **App Store Connect**
   - Upload IPA via Xcode or Transporter app
   - Fill in App Store listing (similar to Play Store)
   - Add screenshots (required sizes: 6.7", 6.5", 5.5")
   - Submit for review

### iOS-Specific Requirements
- Privacy nutrition labels (similar to Android Data Safety)
- App icon (1024x1024)
- Screenshots for all required device sizes
- App review information (demo account credentials if needed)

## 🚀 Launch Checklist

### Before Submitting to Stores:
- [ ] Privacy policy hosted and accessible
- [ ] Delete account feature working
- [ ] All app icons generated
- [ ] Screenshots taken and formatted
- [ ] Store listing content written
- [ ] Release build tested on real device
- [ ] All critical flows working (signup, KYC, payments)
- [ ] Backend API in production and stable
- [ ] Payment gateway (Razorpay) in live mode
- [ ] Customer support email active

### After Submission:
- [ ] Monitor review status daily
- [ ] Prepare to respond to review feedback
- [ ] Set up app analytics (Firebase Analytics)
- [ ] Plan marketing and user acquisition
- [ ] Set up customer support system
- [ ] Monitor crash reports and errors

## 📞 Support

If you encounter issues:
1. Google Play Console: https://support.google.com/googleplay/android-developer
2. App Store Connect: https://developer.apple.com/support/
3. Flutter docs: https://docs.flutter.dev/deployment

## 🔑 Credentials Reference

**Keystore**:
- File: `/Users/ajmal/moozh/moozhayilapp/apps/mobile/android/moozhayil-release.jks`
- Password: `moozhayil2024`
- Alias: `moozhayil`

**Production API**:
- Base URL: https://[your-render-url].onrender.com/api

**Package Name**: `com.moozhayil.moozhayil`

---

**Estimated timeline:**
- Complete remaining tasks: 1-2 days
- Google Play review: 1-7 days
- iOS App Store review: 1-3 days

Good luck with your launch! 🚀
