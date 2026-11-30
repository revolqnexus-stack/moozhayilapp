# KYC Admin Panel Setup Guide

## What You Got

A single HTML file (`ADMIN_KYC_PANEL.html`) that provides a web-based admin interface for approving/rejecting KYC submissions.

**Features:**
- ✅ Login with admin email/password
- ✅ View pending KYC reviews
- ✅ View verified users
- ✅ Approve KYC with one click
- ✅ Reject KYC with reason
- ✅ View user selfie photos
- ✅ Shows PAN/Aadhaar verification status

---

## Setup (5 Minutes)

### Step 1: Update API URL

Open `ADMIN_KYC_PANEL.html` and find line ~260:

```javascript
const API_URL = 'https://your-render-url.onrender.com/api/admin';
```

Change to your actual Render URL:

```javascript
const API_URL = 'https://moozhayilapp.onrender.com/api/admin';
```

### Step 2: Create an Admin User

You need to create an admin account in your database. Run this in your production database:

**Option A: Create via API (if you have a super admin already)**

```bash
curl -X POST https://your-render-url.onrender.com/api/admin/users \
  -H "Authorization: Bearer <super-admin-token>" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@moozhayil.com",
    "password": "your-secure-password",
    "role": "kyc_reviewer",
    "name": "KYC Admin"
  }'
```

**Option B: Create directly in database**

Connect to your Neon database:

```sql
-- Get your DATABASE_URL from Render dashboard
psql "postgresql://neondb_owner:xxx@ep-xxx.us-east-2.aws.neon.tech/neondb?sslmode=require"

-- Create admin user (replace with your details)
INSERT INTO "AdminUser" (
  id, 
  email, 
  password_hash, 
  role, 
  name, 
  "createdAt", 
  "updatedAt"
) VALUES (
  gen_random_uuid(),
  'admin@moozhayil.com',
  '$2b$10$your-bcrypt-hash-here',  -- Use bcrypt to hash your password
  'kyc_reviewer',
  'KYC Admin',
  NOW(),
  NOW()
);
```

**Generate bcrypt hash:**

```bash
# Install bcrypt-cli if you don't have it
npm install -g bcrypt-cli

# Generate hash
bcrypt-cli "your-password" 10
```

### Step 3: Host the HTML File

**Option A: Render Static Site (Recommended - Free)**

1. Create new folder in your repo:
```bash
mkdir -p admin-panel
cp ADMIN_KYC_PANEL.html admin-panel/index.html
git add admin-panel/
git commit -m "Add KYC admin panel"
git push origin main
```

2. Go to Render Dashboard → New → Static Site
3. Connect your GitHub repo
4. Set build command: (leave empty)
5. Set publish directory: `admin-panel`
6. Deploy

**Your admin panel will be at**: `https://moozhayil-admin.onrender.com`

**Option B: GitHub Pages (Free, Easy)**

1. Create a new repo called `moozhayil-admin`
2. Add the HTML file as `index.html`
3. Enable GitHub Pages in repo settings
4. Access at: `https://your-username.github.io/moozhayil-admin`

**Option C: Local File (Works Immediately)**

1. Just double-click `ADMIN_KYC_PANEL.html`
2. It opens in your browser
3. Use it right away (no hosting needed)

---

## Usage

### Login

1. Open the admin panel URL (or the HTML file)
2. Enter your admin email and password
3. Click Login

### Approve KYC

1. Go to "Pending Reviews" tab
2. Click "View" to see the user's selfie (opens in new tab)
3. Verify:
   - ✅ Selfie matches the person
   - ✅ Documents are legitimate
   - ✅ Name matches across documents
4. Click "Approve"
5. User gets `enhanced_verified` status (if Aadhaar verified) or `basic_verified` (if PAN only)

### Reject KYC

1. Click "Reject" button
2. Enter reason (e.g., "Selfie does not match PAN photo", "Fake document detected")
3. User gets notified with the reason

### View Verified Users

Click "Verified Users" tab to see:
- All users who passed KYC
- Their verification status (basic_verified vs enhanced_verified)
- When they were verified
- Which documents they verified (PAN, Aadhaar)

---

## Security Notes

### Admin Roles

Your admin user needs role `kyc_reviewer` to access the KYC panel. Available roles:

- `kyc_reviewer` - Can approve/reject KYC
- `super_admin` - Can do everything
- `auditor` - Can view but not approve/reject
- `support_agent` - Customer support access
- `order_manager` - Order management
- `catalog_manager` - Product catalog
- `finance_manager` - Financial operations

### Step-Up Authentication

For sensitive operations (approve/reject), the backend requires "step-up" authentication. This is already built in the backend but not yet in this simple HTML panel.

**Current behavior:** First approve/reject will fail with "step-up required". You need to call `/admin/auth/step-up` first.

**To add step-up to the HTML panel** (optional, for extra security):

Before calling approve/reject, call:
```javascript
await fetch(`${API_URL}/auth/step-up`, {
  method: 'POST',
  headers: { 
    'Authorization': `Bearer ${authToken}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({ password: 'your-password-again' })
});
```

For MVP, you can disable step-up by removing `requireAdminStepUp` middleware from the routes in `admin.routes.ts`.

---

## What Happens When You Approve

1. **System checks:**
   - Is PAN verified? ✓
   - Is Aadhaar verified? (optional)

2. **Status assigned:**
   - If Aadhaar verified → `enhanced_verified` (can buy/redeem gold)
   - If PAN only → `basic_verified` (limited access)

3. **User notified:**
   - Push notification
   - In-app notification
   - Email (if configured)

4. **Audit log created:**
   - Who approved
   - When
   - User ID
   - IP address (if available)

---

## Troubleshooting

### "Login failed"
- Check admin email/password
- Verify admin user exists in database
- Check API_URL is correct
- Check Render service is running

### "Unauthorized" after login
- Token expired (auto-logout after 24 hours)
- Just login again

### "Cannot approve: PAN verification alone is insufficient"
- User only verified PAN, not Aadhaar
- This is by design for security
- Options:
  1. Wait for user to complete Aadhaar verification
  2. Manually verify their identity through other means
  3. Accept the risk and approve anyway (requires code change)

### Approve button does nothing
- Check browser console for errors
- Verify network requests succeed
- Check step-up authentication requirement (see Security Notes)

### Selfie won't load
- Selfie URL might be wrong
- S3/storage credentials missing
- File doesn't exist

---

## Mobile App User Flow (For Reference)

**What users see:**

1. User submits PAN + Name
2. App shows: "Verification in progress"
3. Status: `in_review`
4. Admin approves via this panel
5. User gets push notification: "KYC Verified!"
6. Status: `enhanced_verified` or `basic_verified`
7. User can now buy/redeem gold (if enhanced)

**If rejected:**
1. User gets notification with reason
2. Status: `rejected`
3. User can resubmit with corrected documents

---

## Next Steps

1. **For MVP:** Use this HTML panel as-is
2. **Post-launch:** Build proper admin dashboard in React/Next.js
3. **Future:** Add Aadhaar OTP verification (then no manual approval needed)

---

## Admin Panel Checklist

- [ ] Update API_URL in HTML file
- [ ] Create admin user in database
- [ ] Host HTML file (Render/GitHub Pages/Local)
- [ ] Test login
- [ ] Test approve on a test user
- [ ] Test reject on a test user
- [ ] Verify notifications work
- [ ] Document admin credentials securely

---

**Security Best Practices:**

1. Use strong admin passwords (16+ chars, random)
2. Don't share admin credentials
3. Regularly audit approval logs
4. Enable 2FA (not built yet, but should be)
5. Host admin panel on HTTPS (Render/GitHub Pages do this automatically)
6. Regularly review verified users for suspicious patterns

**You're ready to launch with manual KYC approval!** 🚀
