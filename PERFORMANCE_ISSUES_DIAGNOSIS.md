# Performance Issues Diagnosis & Fixes

## Issues Reported

1. **Add to Bag takes tons of time** - Slow cart operations
2. **App takes tons of time to reopen** - Slow cold start after app close
3. **Wishlist doesn't show items** - Items added to vault (heart icon) don't appear in Dream Vault

---

## Issue #1: Slow Add to Bag 🛍️

### Root Cause Analysis

Looking at `/apps/mobile/lib/features/shop/screens/product_detail_screen.dart` line 236-288:

```dart
Future<void> _addToBag(BuildContext context, Product product) async {
  // ... auth check ...
  
  setState(() { _addingToBag = true; });
  
  try {
    await ref.read(cartActionsProvider.notifier).addProduct(product.id);  // API call
    setState(() { _addingToBag = false; _bagAddedAck = true; });
    
    await _playAddToBagMotion(context, product);  // ⚠️ Blocking animation
    
    showPremiumSnackBar(...);  // ⚠️ Waits for animation
    
    await Future.delayed(Duration(milliseconds: 1200));  // ⚠️ Intentional delay
  }
}
```

**Problems:**
1. **Sequential blocking operations**: API call → Animation → Snackbar → 1.2s delay
2. **Animation waits for API**: The flying cart animation doesn't start until API completes
3. **1.2 second intentional delay** at the end
4. **No optimistic UI update**: User sees loading state during entire operation

### The Fix

**Option A: Optimistic UI + Background Sync (Recommended)**
```dart
Future<void> _addToBag(BuildContext context, Product product) async {
  final auth = ref.read(authControllerProvider).value;
  if (auth?.step != AuthFlowStep.signedIn) {
    context.push(...);
    return;
  }

  AppHaptics.light();
  
  // Immediate UI feedback
  setState(() {
    _addingToBag = true;
    _bagAddedAck = false;
  });

  // Start animation immediately (don't await)
  if (context.mounted) {
    unawaited(_playAddToBagMotion(context, product));
  }

  // Show success feedback immediately
  if (context.mounted) {
    showPremiumSnackBar(
      context,
      CustomerCopy.addedToBag,
      actionLabel: CustomerCopy.viewBag,
      onAction: () => context.push(AppRoutes.cart),
    );
  }

  setState(() {
    _addingToBag = false;
    _bagAddedAck = true;
  });

  // API call in background (don't block UI)
  unawaited(
    ref.read(cartActionsProvider.notifier).addProduct(product.id).catchError(
      (error) {
        if (context.mounted) {
          showPremiumSnackBar(
            context,
            CustomerCopy.addToBagError,
            haptic: false,
          );
        }
        // Revert optimistic update if needed
      },
    ),
  );

  // Shorter acknowledgment period
  await Future.delayed(const Duration(milliseconds: 400));
  if (mounted) setState(() => _bagAddedAck = false);
}
```

**Option B: Parallel Operations (Less aggressive)**
```dart
Future<void> _addToBag(BuildContext context, Product product) async {
  // ... auth check ...
  
  AppHaptics.light();
  setState(() { _addingToBag = true; _bagAddedAck = false; });
  
  try {
    // Start API call and animation in parallel
    final apiCall = ref.read(cartActionsProvider.notifier).addProduct(product.id);
    
    // Don't wait for API, start animation immediately
    if (context.mounted) {
      unawaited(_playAddToBagMotion(context, product));
    }
    
    // Only wait for API, not animation
    await apiCall;
    
    setState(() { _addingToBag = false; _bagAddedAck = true; });
    AppHaptics.medium();
    
    if (context.mounted) {
      showPremiumSnackBar(
        context,
        CustomerCopy.addedToBag,
        actionLabel: CustomerCopy.viewBag,
        onAction: () => context.push(AppRoutes.cart),
      );
    }
    
    // Reduce delay from 1200ms to 400ms
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) setState(() => _bagAddedAck = false);
  } on ApiException catch (_) {
    // ... error handling ...
  }
}
```

**Performance Impact:**
- Current: ~2-3 seconds (API 500ms + Animation 900ms + Delay 1200ms)
- After fix: ~100-200ms perceived (optimistic) or ~500-900ms (parallel)

---

## Issue #2: Slow App Reopen 🚪

### Root Cause Analysis

Looking at `/apps/mobile/lib/main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (kReleaseMode) {
    GoogleFonts.config.allowRuntimeFetching = false;
  }
  
  await SystemChrome.setPreferredOrientations([...]);  // ⚠️ Blocks startup
  
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  await Hive.initFlutter();  // ⚠️ Blocks startup
  
  runApp(...);
}
```

**Problems:**
1. **Sequential initialization**: Each await blocks the next operation
2. **No splash screen**: User sees blank screen during initialization
3. **Provider retries**: Failed providers retry 3x with exponential backoff (1s, 2s, 4s)
4. **No app lifecycle optimization**: Cold start loads everything

### The Fix

**Step 1: Parallel Initialization**
```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (kReleaseMode) {
    GoogleFonts.config.allowRuntimeFetching = false;
  }

  // Parallel initialization (don't block each other)
  await Future.wait([
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]),
    Hive.initFlutter(),
    // Don't wait for Firebase - it can initialize in background
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .catchError((e) => debugPrint('[Firebase Init Error] $e')),
  ]);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return AppErrorWidget(details: details);
  };

  runApp(const ProviderScope(retry: providerRetry, child: MoozhayilApp()));
}
```

**Step 2: Add Splash Screen**

Create `/apps/mobile/lib/features/splash/splash_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/colors.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // Preload critical data
    await Future.wait([
      ref.read(authControllerProvider.future).catchError((_) => null),
      // Add other critical providers
    ]);
    
    // Minimum splash time for branding
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.burgundyDeep,
      body: Center(
        child: Image.asset(
          'assets/images/moozhayil_logo.png',
          width: 200,
        ),
      ),
    );
  }
}
```

**Step 3: Optimize Provider Retries**

Already in place but verify retry logic is not too aggressive:
```dart
Duration? providerRetry(int retryCount, Object error) {
  if (retryCount >= 2) return null;  // Reduce from 3 to 2
  if (error is ApiException && error.isTransient) {
    return Duration(milliseconds: 500 * retryCount); // 500ms, 1s (instead of 1s, 2s, 4s)
  }
  return null;
}
```

**Performance Impact:**
- Current: 2-5 seconds (sequential + retries)
- After fix: 500ms-1s (parallel + splash + reduced retries)

---

## Issue #3: Wishlist Not Showing Items ❤️

### Root Cause Analysis

Looking at the vault flow:

1. **User taps heart icon** → `VaultAwareProductCard` → `handleVaultSave()`
2. **handleVaultSave()** at `/apps/mobile/lib/features/vault/widgets/vault_save_handler.dart`:
   - Applies optimistic update
   - Calls `vaultActionsProvider.notifier.saveProduct(productId)`
   - Invalidates `vaultItemsProvider`
   - Shows goal start bottom sheet
3. **Dream Vault screen** at `/apps/mobile/lib/features/vault/screens/dream_vault_screen.dart`:
   - Watches `vaultDisplayItemsProvider`
   - Should show items from `vaultItemsProvider`

**Potential Problems:**
1. **Provider invalidation not refreshing UI** - Cache not being cleared properly
2. **Goal bottom sheet dismisses without saving** - User might close it without action
3. **Optimistic update not persisting** - Only in memory, not synced
4. **Display provider override masking real data** - Optimistic cache overriding API response

### Debug Steps

**Step 1: Add logging to trace the issue**

Edit `/apps/mobile/lib/features/vault/providers/vault_provider.dart`:
```dart
Future<AddVaultResponse?> saveProduct(String productId) async {
  final auth = ref.read(authControllerProvider).value;
  print('[VAULT] saveProduct called: $productId, auth: ${auth?.step}');
  
  if (auth?.step != AuthFlowStep.signedIn) {
    print('[VAULT] Guest mode - saving to local store');
    await ref.read(guestVaultStoreProvider.notifier).add(productId);
    return null;
  }

  try {
    print('[VAULT] Calling API to add product $productId');
    final response = await ref.read(vaultRepositoryProvider).add(productId);
    print('[VAULT] API success, vault item ID: ${response.vaultItem.id}');
    
    ref.invalidate(vaultItemsProvider);
    ref.invalidate(vaultProductIdsProvider);
    
    print('[VAULT] Providers invalidated');
    return response;
  } on ApiException catch (error) {
    print('[VAULT] API error: ${error.code} - ${error.message}');
    if (error.code == 'CONFLICT') {
      ref.invalidate(vaultItemsProvider);
      return null;
    }
    rethrow;
  }
}
```

**Step 2: Check if API is actually being called**

Add logging to backend `/apps/api/src/modules/vault/vault.routes.ts` or service:
```typescript
console.log('[VAULT] POST /vault - User:', req.user.userId, 'Product:', req.body.product_id);
```

**Step 3: Verify display provider cache**

Edit `/apps/mobile/lib/features/vault/providers/vault_product_ids_display.dart`:
```dart
@riverpod
Future<Set<String>> displayVaultProductIds(Ref ref) async {
  final override = ref.watch(vaultProductIdsOverrideProvider);
  if (override != null) {
    print('[VAULT DISPLAY] Using override: ${override.length} products');
    return override;
  }
  
  final actual = await ref.watch(effectiveVaultProductIdsProvider.future);
  print('[VAULT DISPLAY] Using actual from API: ${actual.length} products');
  return actual;
}
```

### The Fix (Based on Most Likely Cause)

**Problem**: The optimistic override is not being cleared after successful API call.

Edit `/apps/mobile/lib/features/vault/widgets/vault_save_handler.dart`:
```dart
Future<void> handleVaultSave(
  BuildContext context,
  WidgetRef ref,
  String productId,
) async {
  final ids = ref.read(displayVaultProductIdsProvider);
  final wasSaved = ids.contains(productId);

  if (wasSaved) {
    // ... removal logic (this probably works) ...
    return;
  }

  // Apply optimistic update
  applyOptimisticVaultToggle(ref, productId: productId, saving: true);

  final auth = ref.read(authControllerProvider).value;
  AddVaultResponse? response;
  
  try {
    response = await ref
        .read(vaultActionsProvider.notifier)
        .saveProduct(productId);
    
    // ⚠️ CRITICAL: Clear optimistic override AFTER successful API call
    ref.read(vaultProductIdsOverrideProvider.notifier).state = null;
    
    // Force refresh
    ref.invalidate(vaultItemsProvider);
    ref.invalidate(effectiveVaultProductIdsProvider);
    ref.invalidate(displayVaultProductIdsProvider);  // ← Add this
    
  } on ApiException catch (error) {
    revertOptimisticVaultToggle(ref, productId: productId, wasSaving: true);
    if (context.mounted) {
      showPremiumSnackBar(
        context,
        CustomerErrorCopy.message(error),
        haptic: false,
      );
    }
    return;
  }

  if (!context.mounted) return;

  // ... rest of code ...
}
```

**Alternative Fix**: Check if vault items API is returning empty

Verify backend at `/apps/api/src/modules/vault/vault.service.ts`:
```typescript
// Make sure the query includes the user filter
const items = await prisma.vaultItem.findMany({
  where: {
    userId: userId,  // ← Make sure this is present
    deletedAt: null, // ← Make sure deleted items are filtered
  },
  include: {
    product: { /* ... */ }
  }
});
```

**Performance Impact:**
- Current: Items saved but not visible (cache issue)
- After fix: Items immediately visible in Dream Vault

---

## Testing Checklist

### Add to Bag Performance
- [ ] Open product detail page
- [ ] Click "Add to Bag"
- [ ] Verify button feedback happens within 100ms
- [ ] Verify animation plays while API is loading
- [ ] Check total time from click to snackbar < 1 second

### App Reopen Performance
- [ ] Close app completely (swipe away)
- [ ] Reopen app
- [ ] Time from tap to home screen visible
- [ ] Should be < 1.5 seconds
- [ ] Check Firebase/Hive initialization in background

### Wishlist Functionality
- [ ] Browse shop, tap heart on a product
- [ ] Verify heart fills with animation
- [ ] Navigate to Dream Vault (heart icon in top bar)
- [ ] Verify product appears in vault
- [ ] Tap heart again on same product
- [ ] Verify product removed from vault
- [ ] Close and reopen app
- [ ] Verify vault items persist

---

## Implementation Priority

1. **Wishlist fix** (Highest) - Blocking feature, users losing data
2. **Add to bag optimization** (High) - Poor UX, users think app is frozen
3. **App reopen optimization** (Medium) - Annoying but not blocking

---

## Files to Edit

### Wishlist Fix
- `/apps/mobile/lib/features/vault/widgets/vault_save_handler.dart`
- `/apps/mobile/lib/features/vault/providers/vault_provider.dart` (add logging)
- `/apps/api/src/modules/vault/vault.service.ts` (verify query)

### Add to Bag Fix
- `/apps/mobile/lib/features/shop/screens/product_detail_screen.dart`
- `/apps/mobile/lib/features/cart/providers/cart_provider.dart` (if adding optimistic)

### App Reopen Fix
- `/apps/mobile/lib/main.dart`
- Create `/apps/mobile/lib/features/splash/splash_screen.dart`
- Update `/apps/mobile/lib/app.dart` router to show splash first

---

**Next Steps:**
1. Run the app with logging enabled
2. Add item to wishlist
3. Check Flutter console logs
4. Check backend API logs
5. Navigate to Dream Vault
6. Report what you see in logs
