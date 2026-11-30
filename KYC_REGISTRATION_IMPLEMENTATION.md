# KYC Registration Form - Complete Implementation Plan

## Requirements

**User submits during registration/verification:**
1. Nominee name
2. Nominee relationship (Father, Mother, Spouse, Child, etc.)
3. Document upload (Aadhaar/Passport/Voter ID/Driving License)
   - Formats: JPG, PNG, PDF
   - Max size: 5MB

**Admin views in CRM:**
- All submitted information
- Uploaded documents
- Approve/reject with reason

---

## Database Changes

### ✅ Migration Created
`20261130100000_add_nominee_and_documents/migration.sql`

**Fields added to `kyc_documents` table:**
- `nominee_name` VARCHAR(255)
- `nominee_relationship` VARCHAR(100)
- `additional_document_s3_key` VARCHAR(1000) - S3/R2 storage key
- `additional_document_type` VARCHAR(50) - Type of document
- `additional_document_verified` BOOLEAN - Admin verification flag

### ✅ Schema Updated
`prisma/schema.prisma` - KycDocument model updated

---

## Backend Implementation

### 1. Document Upload Endpoint

**Route:** `POST /api/kyc/upload-document`

**Purpose:** Upload additional KYC document to S3/R2

**Request:**
```typescript
Content-Type: multipart/form-data
{
  file: File (JPG/PNG/PDF, max 5MB)
  document_type: 'aadhaar_card' | 'passport' | 'voter_id' | 'driving_license' | 'other'
}
```

**Response:**
```json
{
  "s3_key": "kyc-docs/user-123/doc-456.pdf",
  "document_type": "aadhaar_card",
  "uploaded_at": "2024-11-30T10:00:00Z"
}
```

**Files to modify:**
- `apps/api/src/modules/kyc/kyc.routes.ts` - Add route
- `apps/api/src/modules/kyc/kyc.controller.ts` - Add controller method
- `apps/api/src/modules/kyc/kyc.service.ts` - Add upload logic
- `apps/api/src/utils/kyc_storage.ts` - Add document upload helper

### 2. Update KYC Submission Endpoint

**Route:** `POST /api/kyc/submit` (new endpoint or update existing)

**Purpose:** Submit complete KYC with nominee and documents

**Request:**
```json
{
  "pan_number": "ABCDE1234F",
  "name": "John Doe",
  "nominee_name": "Jane Doe",
  "nominee_relationship": "Spouse",
  "additional_document_s3_key": "kyc-docs/user-123/aadhaar.jpg",
  "additional_document_type": "aadhaar_card"
}
```

**Response:**
```json
{
  "success": true,
  "kyc_status": "in_review",
  "message": "KYC submitted for review"
}
```

**Files to modify:**
- `apps/api/src/modules/kyc/kyc.schema.ts` - Add nominee validation
- `apps/api/src/modules/kyc/kyc.service.ts` - Store nominee + document

### 3. Admin API Updates

**Route:** `GET /api/admin/kyc/reviews`

**Update response to include:**
```json
{
  "reviews": [
    {
      "user_id": "...",
      "name": "John Doe",
      "nominee_name": "Jane Doe",
      "nominee_relationship": "Spouse",
      "additional_document_url": "/api/admin/kyc/user-123/document",
      "additional_document_type": "aadhaar_card",
      "additional_document_verified": false
    }
  ]
}
```

**New route:** `GET /api/admin/kyc/:userId/document`

**Purpose:** Download/view uploaded document

**Files to modify:**
- `apps/api/src/modules/admin/admin.service.ts` - Include nominee in reviews
- `apps/api/src/modules/admin/admin.controller.ts` - Add document download
- `apps/api/src/modules/admin/admin.routes.ts` - Add document route

---

## Flutter Implementation

### 1. Document Picker Widget

**File:** `apps/mobile/lib/features/kyc/widgets/document_picker.dart`

**Features:**
- Pick from gallery (image_picker)
- Pick PDF (file_picker)
- Show thumbnail/preview
- Size validation (max 5MB)
- Format validation (JPG/PNG/PDF)

### 2. Nominee Input Widget

**File:** `apps/mobile/lib/features/kyc/widgets/nominee_form.dart`

**Fields:**
- Nominee name (text input)
- Nominee relationship (dropdown: Father, Mother, Spouse, Child, Sibling, Other)

### 3. Complete KYC Form Screen

**File:** `apps/mobile/lib/features/kyc/screens/kyc_registration_screen.dart`

**Flow:**
```
1. PAN Number + Name
2. Nominee Name + Relationship
3. Upload Document (Aadhaar/Passport/etc.)
4. Take Selfie
5. Submit for Review
```

**OR integrate into existing KYC flow**

**Files to check:**
- `apps/mobile/lib/features/kyc/screens/` - See existing KYC screens
- Integrate nominee + document into current flow

### 4. API Integration

**Files to modify:**
- `apps/mobile/lib/features/kyc/providers/kyc_provider.dart` - Add upload & submit
- `apps/mobile/lib/core/models/kyc_document.dart` - Add nominee fields

---

## Admin Panel Updates

### HTML Admin Panel

**File:** `ADMIN_KYC_PANEL.html`

**Updates needed:**

1. **Pending Reviews Table** - Add columns:
   - Nominee name
   - Nominee relationship
   - Document type
   - View Document button

2. **Document Viewer** - Add modal/new tab:
   - Display image (JPG/PNG)
   - Display PDF (embedded or download)

3. **Approval Form** - Update:
   - Checkbox: "Document verified"
   - Show nominee info in approval summary

---

## Security Considerations

### Document Storage
- Store in S3/R2 with encryption
- Use signed URLs for viewing (expires in 15 min)
- Never expose S3 keys directly
- Access control: Only admin can view documents

### File Upload Validation
- Mime type validation (backend)
- File size limit (5MB)
- Virus scanning (optional, recommended for production)
- Sanitize filenames

### Nominee Privacy
- Encrypt nominee name in database (optional)
- Audit log all document views
- Admin access only

---

## Implementation Order

### Phase 1: Backend (2-3 hours)
1. ✅ Database migration
2. ✅ Schema update
3. ⏳ Document upload endpoint
4. ⏳ Update KYC submission
5. ⏳ Update admin API

### Phase 2: Flutter (2-3 hours)
1. ⏳ Document picker widget
2. ⏳ Nominee form widget
3. ⏳ Integrate into KYC flow
4. ⏳ API integration
5. ⏳ Testing

### Phase 3: Admin Panel (1 hour)
1. ⏳ Update pending reviews table
2. ⏳ Add document viewer
3. ⏳ Update approval UI

---

## Testing Checklist

### Backend
- [ ] Upload JPG document
- [ ] Upload PNG document
- [ ] Upload PDF document
- [ ] Reject oversized file (>5MB)
- [ ] Reject invalid format
- [ ] Submit KYC with nominee
- [ ] Admin can view document
- [ ] Admin can approve with document check

### Flutter
- [ ] Pick image from gallery
- [ ] Pick PDF from files
- [ ] Show document preview
- [ ] Upload document successfully
- [ ] Submit KYC with all fields
- [ ] Error handling (network fail, invalid file)

### Admin Panel
- [ ] See nominee in pending reviews
- [ ] View uploaded document
- [ ] Approve KYC with document verification
- [ ] Reject with reason

---

## Current Status

### ✅ Completed
- Database migration created
- Schema updated
- Implementation plan documented

### ⏳ Next Steps
1. Apply database migration to production
2. Build backend upload endpoint
3. Update KYC submission flow
4. Build Flutter document picker
5. Integrate into registration flow
6. Update admin panel

---

## Deployment Steps

### Database Migration
```bash
cd /Users/ajmal/moozh/moozhayilapp/apps/api

# Test locally first
DATABASE_URL="postgresql://..." npx prisma migrate deploy

# Then production
DATABASE_URL="<production-db-url>" npx prisma migrate deploy
```

### Backend Deploy
```bash
git add apps/api/
git commit -m "Add nominee and document upload to KYC"
git push origin main
# Render auto-deploys
```

### Flutter Build
```bash
cd apps/mobile
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## Questions to Answer

1. **Document type options** - Which documents should we accept?
   - [x] Aadhaar card
   - [x] Passport
   - [x] Voter ID
   - [x] Driving License
   - [ ] Others?

2. **Nominee relationship options:**
   - [x] Father
   - [x] Mother
   - [x] Spouse
   - [x] Child
   - [x] Sibling
   - [x] Other

3. **When to collect nominee?**
   - Option A: During initial registration
   - Option B: During KYC verification
   - Option C: Before first purchase
   - **Recommendation:** During KYC verification (Option B)

4. **Is nominee mandatory?**
   - Option A: Required (block until provided)
   - Option B: Optional (can skip)
   - **Recommendation:** Required for enhanced_verified status

---

## Files That Will Be Modified

### Backend
- `prisma/schema.prisma` ✅
- `prisma/migrations/.../migration.sql` ✅
- `apps/api/src/modules/kyc/kyc.schema.ts` ⏳
- `apps/api/src/modules/kyc/kyc.service.ts` ⏳
- `apps/api/src/modules/kyc/kyc.controller.ts` ⏳
- `apps/api/src/modules/kyc/kyc.routes.ts` ⏳
- `apps/api/src/utils/kyc_storage.ts` ⏳
- `apps/api/src/modules/admin/admin.service.ts` ⏳
- `apps/api/src/modules/admin/admin.controller.ts` ⏳
- `apps/api/src/modules/admin/admin.routes.ts` ⏳

### Flutter
- `apps/mobile/lib/features/kyc/widgets/document_picker.dart` ⏳ (new)
- `apps/mobile/lib/features/kyc/widgets/nominee_form.dart` ⏳ (new)
- `apps/mobile/lib/features/kyc/screens/kyc_registration_screen.dart` ⏳
- `apps/mobile/lib/features/kyc/providers/kyc_provider.dart` ⏳
- `apps/mobile/lib/core/models/kyc_document.dart` ⏳
- `apps/mobile/pubspec.yaml` ⏳ (add file_picker package)

### Admin Panel
- `ADMIN_KYC_PANEL.html` ⏳

### Documentation
- `KYC_REGISTRATION_IMPLEMENTATION.md` ✅ (this file)

---

**Estimated total time:** 5-7 hours

**Priority:** HIGH - Blocks user registration for production

**Dependencies:**
- S3/R2 storage (already configured ✅)
- Prisma (already configured ✅)
- Flutter image_picker (already installed ✅)
- Need to add: file_picker package

**Ready to implement?** Let me know if you want me to proceed with Phase 1 (Backend).
