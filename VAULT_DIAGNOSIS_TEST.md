# Dream Vault Diagnosis - Test Protocol

## Diagnostic Logging Added

### Backend (API)
- `/apps/api/src/modules/vault/vault.controller.ts` - Request/response logging
- `/apps/api/src/modules/vault/vault.service.ts` - Database query logging

### Frontend (Flutter)
- `/apps/mobile/lib/features/vault/providers/vault_provider.dart` - API calls and provider invalidation
- `/apps/mobile/lib/features/vault/providers/vault_product_ids_display.dart` - Optimistic override and cache behavior
- `/apps/mobile/lib/features/vault/widgets/vault_save_handler.dart` - User action flow

## Test Procedure

### Step 1: Deploy Backend with Logging

```bash
cd /Users/ajmal/moozh/moozhayilapp
git add apps/api/src/modules/vault/
git commit -m "Add Dream Vault diagnostic logging"
git push origin main
```

Wait for Render to deploy (~2 minutes). Check deployment at:
https://dashboard.render.com → Your service → Logs

### Step 2: Run Flutter App with Logging

```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/mobile
flutter run --release  # Or --profile for better performance
```

**Important**: Use `--release` or `--profile`, NOT debug mode. Debug mode has different provider behavior.

### Step 3: Execute Test Cases

#### TEST 1: Basic Save While Signed In

**Actions:**
1. Sign in to the app
2. Navigate to Shop
3. Find any product
4. Tap the heart icon (wishlist)
5. Wait for goal bottom sheet to appear
6. **Option A**: Select "Start Saving" and create a goal
7. **Option B**: Dismiss the sheet (tap outside or back button)
8. Navigate to Dream Vault (heart icon in top bar)

**Expected Logs (Flutter Console):**

```
[VAULT HANDLER] handleVaultSave called for product: <product-id>
[VAULT HANDLER] Product not in vault
[VAULT HANDLER] Adding product to vault
[VAULT DISPLAY] Override set to 1 products: {<product-id>}
[VAULT] saveProduct called: <product-id>
[VAULT] Auth state: AuthFlowStep.signedIn
[VAULT] Calling API POST /vault
[VAULT] API success - vault item ID: <vault-item-id>
[VAULT] Invalidating vaultItemsProvider and vaultProductIdsProvider
[VAULT HANDLER] Save successful, response: received
[VAULT HANDLER] Showing goal start bottom sheet
[VAULT HANDLER] Goal sheet dismissed
[VAULT] vaultItems: Fetching from API
[VAULT] vaultItems: Received 1 items from API
[VAULT DISPLAY] New server data received: 1 products
[VAULT DISPLAY] Override cleared
[VAULT DISPLAY] Returning server data: 1 products
```

**Expected Backend Logs (Render):**

```
[VAULT] POST /vault - User: <user-id> Product: <product-id>
[VAULT SERVICE] add() called - User: <user-id> Product: <product-id>
[VAULT SERVICE] Vault item saved: <vault-item-id> (new)
[VAULT] POST /vault - Success, item ID: <vault-item-id>
[VAULT] GET /vault - User: <user-id>
[VAULT SERVICE] list() called for user: <user-id>
[VAULT SERVICE] Found 1 vault items in database
[VAULT] GET /vault - Returning 1 items
```

**Check Dream Vault Screen:**
- [ ] Product appears in the list
- [ ] Product image loads
- [ ] Product name, weight, price display correctly
- [ ] Heart icon on product card shows filled

---

#### TEST 2: Save as Guest, Then Sign In

**Actions:**
1. Sign out (or use fresh install)
2. Navigate to Shop
3. Tap heart on a product
4. Sign-in prompt should appear - **dismiss it**
5. Sign in normally (not from the prompt)
6. Navigate to Dream Vault

**Expected Logs (Flutter Console):**

```
[VAULT HANDLER] handleVaultSave called for product: <product-id>
[VAULT] saveProduct called: <product-id>
[VAULT] Auth state: AuthFlowStep.signedOut
[VAULT] Guest mode - saving to local Hive store
[VAULT HANDLER] Save successful, response: null
[VAULT HANDLER] Guest mode, showing sign-in prompt

# After sign-in:
[VAULT] Syncing guest vault after auth
[VAULT] saveProduct called: <product-id>
[VAULT] Calling API POST /vault
[VAULT] API success - vault item ID: <vault-item-id>
```

**Check:**
- [ ] Guest-saved items sync to server after sign-in
- [ ] Items appear in Dream Vault

---

#### TEST 3: Duplicate Save (CONFLICT)

**Actions:**
1. Save a product to vault
2. Wait for it to appear in Dream Vault
3. Go back to shop
4. Tap heart on **the same product** again

**Expected Logs:**

```
[VAULT HANDLER] handleVaultSave called for product: <product-id>
[VAULT HANDLER] Product already in vault
[VAULT HANDLER] Removing product from vault
[VAULT] Calling API DELETE /vault/products/<product-id>
[VAULT HANDLER] Remove successful
```

**OR (if bug exists):**

```
[VAULT HANDLER] Product not in vault  # ← BUG: Should say "already in vault"
[VAULT] API error: CONFLICT - Product is already in Dream Vault
[VAULT HANDLER] Save failed: CONFLICT
```

**Check:**
- [ ] Does the app correctly detect the product is already saved?
- [ ] Or does it try to save again and get CONFLICT?

---

#### TEST 4: Dismiss Goal Sheet

**Actions:**
1. Save a new product
2. When goal bottom sheet appears, **immediately dismiss** (swipe down or tap outside)
3. Navigate to Dream Vault

**Expected:**
- [ ] Product should still appear in Dream Vault
- [ ] Dismissing goal sheet should NOT remove the saved item

**If product missing:**
- Check logs for: "Goal sheet dismissed" followed by any remove calls
- This would indicate a bug in the bottom sheet dismiss handler

---

#### TEST 5: Kill and Reopen App

**Actions:**
1. Save multiple products to vault
2. Verify they appear in Dream Vault
3. **Force close** the app (swipe away from recent apps)
4. Reopen app
5. Navigate to Dream Vault

**Expected:**
- [ ] All saved items still appear
- [ ] No duplicate items
- [ ] Items load from cache while API fetches in background

**Check Logs:**

```
[VAULT] vaultItems: Fetching from API
[VAULT DISPLAY] Loading, returning cache: 3 products  # Shows cached items
[VAULT] vaultItems: Received 3 items from API  # Then updates from server
[VAULT DISPLAY] New server data received: 3 products
```

---

#### TEST 6: Network Failure

**Actions:**
1. Enable airplane mode on device
2. Try to save a product
3. Disable airplane mode
4. Check Dream Vault

**Expected Logs:**

```
[VAULT] Calling API POST /vault
[VAULT] API error: CONNECTION - Network request failed
[VAULT HANDLER] Save failed: CONNECTION
```

**Expected UI:**
- [ ] Error snackbar appears
- [ ] Heart icon reverts to empty (unfilled)
- [ ] Product NOT in vault (optimistic update reverted)

---

## Common Failure Patterns

### Pattern A: Backend Saves but UI Doesn't Update

**Symptoms:**
- Backend logs show successful save
- Flutter logs show API success
- Product doesn't appear in Dream Vault

**Logs to check:**
```
[VAULT] vaultItems: Fetching from API
[VAULT] vaultItems: Received 0 items from API  # ← Should be 1
```

**Diagnosis:**
- Database query is filtering out the item
- User ID mismatch (saved under wrong user)
- `removedAt` is not null

**Check database directly:**
```sql
SELECT * FROM "DreamVaultItem" 
WHERE "userId" = '<user-id>' 
AND "removedAt" IS NULL
ORDER BY "addedAt" DESC;
```

---

### Pattern B: Optimistic Override Never Clears

**Symptoms:**
- Item appears immediately (optimistic)
- Item stays visible in shop heart icon
- Item NOT in Dream Vault list

**Logs to check:**
```
[VAULT DISPLAY] Override set to 1 products
[VAULT] API success
# Missing: "[VAULT DISPLAY] Override cleared"
```

**Diagnosis:**
- `effectiveVaultProductIdsProvider` listener not firing
- Provider invalidation not triggering refetch
- Override clearing logic skipped

---

### Pattern C: Guest Vault Not Syncing

**Symptoms:**
- Save items as guest
- Sign in
- Items don't appear in vault

**Logs to check:**
```
# Should see after sign-in:
[VAULT] Syncing guest vault after auth

# If missing, check auth provider:
grep "syncGuestVaultAfterAuth" in auth flow
```

---

## Diagnostic Questions

Based on the logs, answer these:

1. **Does POST /vault succeed on backend?**
   - [ ] Yes - returns 201 with vault_item
   - [ ] No - returns error
   - [ ] Request never arrives

2. **Does Flutter receive the response?**
   - [ ] Yes - "[VAULT] API success"
   - [ ] No - "[VAULT] API error"

3. **Does provider invalidation trigger refetch?**
   - [ ] Yes - "[VAULT] vaultItems: Fetching from API" after save
   - [ ] No - no fetch log after invalidate

4. **Does GET /vault return the item?**
   - [ ] Yes - backend logs show N items returned
   - [ ] No - returns 0 items despite successful save

5. **Does optimistic override clear?**
   - [ ] Yes - "[VAULT DISPLAY] Override cleared"
   - [ ] No - override stays active

6. **Does Dream Vault screen receive the data?**
   - [ ] Check if vaultDisplayItemsProvider emits new data
   - [ ] Check if UI rebuilds when data changes

---

## Next Steps After Testing

### If Backend Saves but UI Doesn't Update:
→ Problem is in provider invalidation or display logic
→ Check Pattern A above

### If Backend Doesn't Save:
→ Problem is in API call or authentication
→ Check user ID, token, request payload

### If Save Succeeds but Disappears on Navigation:
→ Problem is in optimistic override logic
→ Check Pattern B above

### If Works in Shop but Not in Dream Vault Screen:
→ Problem is in vaultDisplayItemsProvider filtering
→ Check vault_list_display.dart

---

## Report Format

After running all tests, provide:

```
TEST 1 (Basic Save): [PASS/FAIL]
Logs: [paste relevant logs]
Issue: [describe what went wrong]

TEST 2 (Guest): [PASS/FAIL]
...

Backend Saves: [YES/NO]
UI Updates: [YES/NO]
Override Clears: [YES/NO]
Persistence: [YES/NO]

Root Cause: [your diagnosis]
```

---

**Run the tests now and report back with the logs!**
