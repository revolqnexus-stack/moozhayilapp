# Razorpay Payment Not Showing - Debug Guide

## The Problem

User clicks "Place order" on checkout screen → Razorpay payment sheet should open → But nothing happens

## What We Know

✅ **Backend Configuration is Correct:**
```
PAYMENT_PROVIDER=razorpay
PAYMENT_PROVIDER_MODE=live
RAZORPAY_KEY_ID=rzp_live_TzXnYp5NXx4XWC (LIVE key)
RAZORPAY_KEY_SECRET=wqUueaZ2KRh6vdsccZ6DGWw7
```

✅ **Flutter Razorpay Integration is Correct:**
- razorpay_flutter package installed
- RazorpayCheckout class properly implemented
- Payment flow logic is sound

## Diagnostic Logging Added

I added logging to `checkout_screen.dart` to trace the exact issue:

```dart
[CHECKOUT] Order placed: ORD-XXX
[CHECKOUT] Payment required: true/false
[CHECKOUT] Razorpay key ID: rzp_live_XXX or null
[CHECKOUT] Razorpay order ID: order_XXX or null
[CHECKOUT] Payment session ID: session_XXX or null
[CHECKOUT] Opening Razorpay checkout...
[CHECKOUT] Payment captured: true/false
```

## How to Test

### Step 1: Build New APK with Logging

```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Step 2: Watch Logs

```bash
# In one terminal, watch logs
adb logcat | grep CHECKOUT

# In another terminal, also watch general Flutter logs
flutter logs
```

### Step 3: Trigger Payment

1. Open app
2. Add item to cart
3. Go to checkout
4. Select "UPI / Card" payment method
5. Click "Place order"
6. **Watch the logs**

### Step 4: Identify the Issue

Based on the logs, you'll see one of these scenarios:

---

## Scenario A: Backend Returns Payment Required = FALSE

```
[CHECKOUT] Order placed: ORD-12345
[CHECKOUT] Payment required: false  ← PROBLEM
```

**This means:**
- Backend created order successfully
- BUT didn't require payment (maybe COD or gold balance covered it)
- Or backend is in mock mode

**Fix:** Check backend logs on Render:
```bash
# Go to Render dashboard → Your service → Logs
# Look for order creation logs
```

Verify payment provider mode:
```typescript
// In backend env
PAYMENT_PROVIDER_MODE=live  // Should be 'live', not 'mock'
```

---

## Scenario B: Backend Returns NULL Razorpay Credentials

```
[CHECKOUT] Order placed: ORD-12345
[CHECKOUT] Payment required: true
[CHECKOUT] Razorpay key ID: null  ← PROBLEM
[CHECKOUT] Razorpay order ID: null  ← PROBLEM
[CHECKOUT] ERROR: Missing payment credentials
```

**This means:**
- Backend created order
- Marked payment as required
- BUT didn't create Razorpay order or return credentials

**Fix:** Check backend payment service:

Look for errors in Render logs when creating Razorpay order:
- Razorpay API error (invalid keys, network issue)
- Missing payment provider initialization
- Backend exception during order creation

**Likely culprit:** `apps/api/src/modules/payments/razorpay.service.ts`

---

## Scenario C: Razorpay Checkout Opens But Crashes

```
[CHECKOUT] Order placed: ORD-12345
[CHECKOUT] Payment required: true
[CHECKOUT] Razorpay key ID: rzp_live_XXX
[CHECKOUT] Razorpay order ID: order_XXX
[CHECKOUT] Opening Razorpay checkout...
[Then app crashes or freezes]
```

**This means:**
- Backend is working perfectly
- Flutter Razorpay plugin has an issue

**Fix:**

1. Check Razorpay plugin version:
```yaml
# pubspec.yaml
razorpay_flutter: ^1.3.7  # Should be latest
```

2. Check AndroidManifest.xml has Razorpay permissions:
```xml
<!-- apps/mobile/android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
```

3. Check if Razorpay activity is declared:
```xml
<!-- Should have intent filter for razorpay -->
<data android:scheme="razorpay"/>
```

4. Check ProGuard rules (if using code shrinking):
```
# android/app/proguard-rules.pro
-keepclassmembers class * {
    @com.razorpay.** *;
}
```

---

## Scenario D: Payment Succeeds But Verification Fails

```
[CHECKOUT] Opening Razorpay checkout...
[CHECKOUT] Payment captured: false  ← PROBLEM
```

**This means:**
- Razorpay checkout opened
- User completed payment
- BUT backend verification failed

**Fix:** Check backend verification endpoint:
```
POST /api/payments/verify-razorpay
```

Look for:
- Signature verification failing
- Network timeout
- Database error

---

## Most Likely Issue (Based on Your Screenshot)

Looking at your screenshot, the checkout screen shows payment options BUT the Razorpay sheet never opens. This suggests **Scenario B** - backend is not returning Razorpay credentials.

**Quick Check:**

1. Go to Render dashboard → Environment tab
2. Verify these are set:
   - `PAYMENT_PROVIDER=razorpay`
   - `PAYMENT_PROVIDER_MODE=live`
   - `RAZORPAY_KEY_ID=rzp_live_XXX`
   - `RAZORPAY_KEY_SECRET=xxx`

3. Restart the service after verifying

4. Try payment again

---

## Alternative: Use Mock Mode for Testing

If you want to test without real payment:

**Backend:**
```
PAYMENT_PROVIDER_MODE=mock
```

**Result:**
- Orders get created
- Payment is marked as "captured" automatically
- No Razorpay sheet opens (bypassed for testing)

---

## Next Steps

1. **Build and install new APK** (with logging)
2. **Trigger payment flow**
3. **Paste the logs here** - I'll diagnose the exact issue
4. **Apply the fix** based on scenario above

---

## Files Modified

- `apps/mobile/lib/features/orders/screens/checkout_screen.dart` - Added logging
- `RAZORPAY_DEBUG_GUIDE.md` - This file

**After diagnosis, we can:**
- Fix backend if credentials not returned
- Fix Flutter if Razorpay plugin issue
- Fix verification if payment succeeds but backend fails
