# App Store Preparation Guide

## ✅ COMPLETED

### 1. Privacy Policy & Terms of Service
- Created Privacy Policy (PRIVACY_POLICY.md)
- Created Terms of Service (TERMS_OF_SERVICE.md)
- Created hosted HTML versions (public/privacy.html, public/terms.html)

**URLs (after hosting on Render or GitHub Pages):**
- Privacy: `https://your-domain.com/privacy.html`
- Terms: `https://your-domain.com/terms.html`

---

## 📋 TODO LIST

### 2. Android Keystore (CRITICAL)

**Check if keystore exists:**
```bash
ls -la ~/upload-keystore.jks
# or
ls -la android/app/upload-keystore.jks
```

**If not found, create new keystore:**
```bash
keytool -genkey -v -keystore ~/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload \
  -storetype JKS
```

**Enter when prompted:**
- Password: (create a strong password, SAVE IT!)
- First and last name: Moozhayil Jewellery
- Organizational unit: Engineering
- Organization: Moozhayil Jewellery
- City: Pala
- State: Kerala
- Country code: IN

**Configure in Android:**

1. Create `android/key.properties`:
```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=/Users/ajmal/upload-keystore.jks
```

2. Update `android/app/build.gradle`:
```gradle
// Add before android { }
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    // ... existing config ...
    
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    
    buildTypes {
        release {
            signingConfig signingConfigs.release
            // ... existing release config ...
        }
    }
}
```

3. Add to `.gitignore`:
```
android/key.properties
*.jks
*.keystore
```

---

### 3. iOS Certificates & Provisioning

**Prerequisites:**
- Apple Developer Account ($99/year)
- Mac computer with Xcode

**Steps:**

1. **Create App ID:**
   - Go to https://developer.apple.com
   - Certificates, Identifiers & Profiles → Identifiers
   - Register new identifier: `com.moozhayil.gold`
   - Enable capabilities: Push Notifications, In-App Purchase

2. **Create Certificates:**
   - Xcode → Preferences → Accounts
   - Add Apple ID
   - Manage Certificates → Create iOS Distribution Certificate

3. **Create Provisioning Profile:**
   - developer.apple.com → Profiles
   - Create new: App Store Distribution
   - Select App ID: `com.moozhayil.gold`
   - Download and double-click to install

4. **Configure in Xcode:**
   ```bash
   cd apps/mobile
   open ios/Runner.xcworkspace
   ```
   - Select Runner target
   - Signing & Capabilities
   - Team: Select your Apple Developer team
   - Bundle Identifier: `com.moozhayil.gold`
   - Automatically manage signing: ✓

**Later: Build iOS app:**
```bash
flutter build ios --release
# Then archive in Xcode and upload to App Store Connect
```

---

### 4. App Icons (All Sizes)

**Android Icons Needed:**
- `mipmap-mdpi/ic_launcher.png` - 48x48px
- `mipmap-hdpi/ic_launcher.png` - 72x72px
- `mipmap-xhdpi/ic_launcher.png` - 96x96px
- `mipmap-xxhdpi/ic_launcher.png` - 144x144px
- `mipmap-xxxhdpi/ic_launcher.png` - 192x192px

**iOS Icons Needed:**
- `AppIcon.appiconset/` - Various sizes (20x20 to 1024x1024)

**Generate Icons Automatically:**

1. **Install flutter_launcher_icons:**
```bash
cd apps/mobile
flutter pub add --dev flutter_launcher_icons
```

2. **Create `flutter_launcher_icons.yaml`:**
```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/app_icon.png"  # 1024x1024 PNG
  adaptive_icon_background: "#2c1810"  # Brand brown
  adaptive_icon_foreground: "assets/icon/app_icon_foreground.png"
```

3. **Place master icon:**
   - Create 1024x1024px PNG: `assets/icon/app_icon.png`
   - Gold jewelry icon on transparent background

4. **Generate:**
```bash
flutter pub run flutter_launcher_icons
```

**Icon Design Guidelines:**
- Use Moozhayil Jewellery logo or gold jewelry symbol
- Brand colors: Gold (#c4961a) on dark brown (#2c1810)
- Keep it simple and recognizable at small sizes
- No text in icon (iOS guidelines)

---

### 5. Screenshots for Stores

**Required Screenshots:**

**Android (Google Play):**
- Phone: 2-8 screenshots
  - Min: 320px
  - Max: 3840px
  - Ratio: 16:9 or 9:16
- 7-inch tablet: 2-8 screenshots (optional but recommended)
- 10-inch tablet: 2-8 screenshots (optional)

**iOS (App Store):**
- 6.5" Display (iPhone 14 Pro Max): 1290x2796px
- 5.5" Display (iPhone 8 Plus): 1242x2208px
- 12.9" iPad Pro: 2048x2732px (optional)

**Screenshots to Capture:**

1. **Home Screen** - Gold savings dashboard
2. **Shop** - Jewelry catalog
3. **Schemes** - 11-month savings scheme
4. **Dream Vault** - Wishlist feature
5. **Cart & Checkout** - Purchase flow
6. **My Gold** - Gold balance and transactions
7. **Profile & KYC** - User profile
8. **Order Confirmation** - Success state

**How to Capture:**

1. **Use emulator/simulator:**
```bash
# Android (Pixel 6)
flutter emulators --launch Pixel_6_API_33

# iOS (iPhone 14 Pro Max)
open -a Simulator
# Select iPhone 14 Pro Max
```

2. **Take screenshots:**
   - Android: Cmd+S (or sidebar camera button)
   - iOS: Cmd+S

3. **Add marketing overlays** (optional but recommended):
   - Use Figma/Canva to add captions
   - Example: "Save Gold Daily 💰", "Track Your Investment 📈"

---

### 6. Store Listings

**App Name:**
- **Primary:** "Moozhayil Gold"
- **Subtitle (iOS):** "Digital Gold Savings & Jewelry"

**Short Description (80 chars):**
"Save gold digitally, buy jewelry schemes, convert to physical gold instantly."

**Full Description:**

```
Moozhayil Gold - Your Trusted Digital Gold Savings Partner

Save gold, buy schemes, and convert to beautiful jewelry from Moozhayil Jewellery, Pala's trusted name in gold since [founding year].

✨ KEY FEATURES

💰 Digital Gold Savings
• Buy 22K and 24K gold starting from ₹100
• Real-time market prices
• Secure storage backed by physical gold

🎯 11-Month Schemes
• Systematic gold savings plans
• Earn bonus gold on completion
• Flexible monthly installments

💍 Dream Vault
• Wishlist your favorite jewelry designs
• Track prices and affordability
• Convert digital gold to physical jewelry

📦 Physical Delivery
• Convert digital gold to coins, bars, or jewelry
• Doorstep delivery across India
• Fully insured shipping

🔒 100% Secure & Regulated
• KYC-verified platform
• Encrypted transactions
• Compliant with Indian gold trading laws
• PAN and Aadhaar verification

📊 Track Your Investment
• Real-time gold balance
• Transaction history
• Scheme progress tracking
• Price alerts and notifications

🏆 Why Moozhayil Gold?

• Trusted jeweler with [X] years in Pala, Kerala
• Transparent pricing with no hidden charges
• Easy redemption and delivery
• Customer support in Malayalam, English, Hindi

Download now and start your gold savings journey! 🌟

📍 Visit our showroom:
Moozhayil Jewellery
Pala Main Road, Kottayam
Kerala - 686575

📞 Support: +91 9447042963
📧 Email: support@moozhayilgold.com

Terms: https://your-domain.com/terms.html
Privacy: https://your-domain.com/privacy.html
```

**Keywords (100 chars max, comma-separated):**

**Android:**
"gold,jewelry,savings,investment,digital gold,22k,24k,schemes,moozhayil,pala,kerala,jewellery,buy gold"

**iOS:**
"gold savings,digital gold,jewelry,investment,schemes,22k gold,24k gold,buy gold,indian gold"

**Category:**
- **Primary:** Finance / Shopping
- **Secondary:** Lifestyle

**Content Rating:**
- Everyone / 4+ (no mature content)

**What's New (Release Notes):**
```
Version 1.0.0

🎉 Initial Release

• Digital gold savings (22K & 24K)
• 11-month savings schemes
• Dream Vault wishlist
• KYC verification (PAN, Aadhaar, Nominee)
• Physical gold delivery
• Secure payment gateway (Razorpay)
• Real-time gold prices
• Order tracking
• Profile management

Start saving gold today with Moozhayil! 💰
```

---

## 🚀 DEPLOYMENT URLS

**After creating these, host on Render Static Site or GitHub Pages:**

1. **Privacy Policy:** https://moozhayilgold.com/privacy.html
2. **Terms of Service:** https://moozhayilgold.com/terms.html
3. **Support Email:** support@moozhayilgold.com
4. **Website (optional):** https://moozhayilgold.com

**To host on Render:**
1. Push `public/` folder to GitHub
2. Create new Static Site on Render
3. Connect to GitHub repo
4. Publish directory: `public`
5. Deploy

**URLs for app config:**
- `apps/mobile/pubspec.yaml` → Update app name, description
- `android/app/src/main/AndroidManifest.xml` → Update package name
- `ios/Runner/Info.plist` → Update bundle ID, app name

---

## ✅ CHECKLIST BEFORE SUBMISSION

### Android (Google Play Console)
- [ ] Signed APK/AAB with upload keystore
- [ ] Privacy Policy URL added
- [ ] Content rating questionnaire completed
- [ ] Target API level 34 (Android 14)
- [ ] Screenshots uploaded (phone + tablet)
- [ ] Store listing complete (description, keywords)
- [ ] Contact email: support@moozhayilgold.com
- [ ] App icon (512x512 PNG)

### iOS (App Store Connect)
- [ ] Provisioning profile configured
- [ ] Archive uploaded via Xcode
- [ ] Privacy Policy URL added
- [ ] Screenshots uploaded (iPhone + iPad)
- [ ] Store listing complete
- [ ] Age rating completed
- [ ] Export compliance documentation
- [ ] Support URL: https://moozhayilgold.com
- [ ] App icon (1024x1024 PNG)

---

## 📞 NEXT STEPS

1. **Host Privacy & Terms** - Deploy public/ folder
2. **Create Keystore** - Follow Android section
3. **Generate Icons** - Use flutter_launcher_icons
4. **Take Screenshots** - Use emulator/simulator
5. **Write Store Listing** - Copy from above
6. **Build Signed APK** - `flutter build appbundle --release`
7. **Submit to Google Play** - Upload to Play Console
8. **iOS: Get certificates** - Requires Apple Developer Account
9. **Build iOS Archive** - Xcode → Product → Archive
10. **Submit to App Store** - Upload via Xcode

**Timeline Estimate:**
- Android submission: 2-4 hours
- Google Play review: 1-7 days
- iOS setup (with account): 4-6 hours
- App Store review: 2-5 days

Need help with any specific step? Let me know!
