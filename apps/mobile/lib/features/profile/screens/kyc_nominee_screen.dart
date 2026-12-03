import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/inputs/input_field.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../providers/kyc_provider.dart';

class KycNomineeScreen extends ConsumerStatefulWidget {
  const KycNomineeScreen({super.key});

  @override
  ConsumerState<KycNomineeScreen> createState() => _KycNomineeScreenState();
}

class _KycNomineeScreenState extends ConsumerState<KycNomineeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomineeNameController = TextEditingController();
  final _relationshipController = TextEditingController();
  
  File? _selectedDocument;
  String _documentType = 'address_proof';
  bool _isUploading = false;

  @override
  void dispose() {
    _nomineeNameController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final picker = ImagePicker();
    
    final result = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (result == null || !mounted) return;

    try {
      final XFile? image = await picker.pickImage(
        source: result,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        setState(() => _selectedDocument = File(image.path));
      }
    } catch (error) {
      if (mounted) {
        showPremiumSnackBar(
          context,
          'Failed to pick document: ${error.toString()}',
          haptic: false,
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedDocument == null) {
      showPremiumSnackBar(
        context,
        'Please upload a document (address proof, ID, etc.)',
        haptic: false,
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      // 1. Get presigned upload URL
      final fileBytes = await _selectedDocument!.readAsBytes();
      final fileSizeBytes = fileBytes.length;
      
      // Determine content type
      String contentType = 'image/jpeg';
      final path = _selectedDocument!.path.toLowerCase();
      if (path.endsWith('.png')) {
        contentType = 'image/png';
      } else if (path.endsWith('.pdf')) {
        contentType = 'application/pdf';
      }

      final uploadData = await ref
          .read(kycFlowActionsProvider.notifier)
          .generateDocumentUploadUrl(
            contentType: contentType,
            fileSizeBytes: fileSizeBytes,
          );

      // 2. Upload file to S3
      final client = HttpClient();
      try {
        final request = await client.putUrl(Uri.parse(uploadData['upload_url']!));
        request.headers.set('Content-Type', contentType);
        request.headers.set('Content-Length', fileSizeBytes.toString());
        request.add(fileBytes);
        
        final response = await request.close();
        if (response.statusCode != 200) {
          throw Exception('Upload failed with status ${response.statusCode}');
        }
      } finally {
        client.close();
      }

      // 3. Submit KYC with nominee
      await ref.read(kycFlowActionsProvider.notifier).submitWithNominee(
            nomineeName: _nomineeNameController.text.trim(),
            nomineeRelationship: _relationshipController.text.trim(),
            additionalDocumentS3Key: uploadData['s3_key']!,
            additionalDocumentType: _documentType,
          );

      if (!mounted) return;

      showPremiumSnackBar(
        context,
        'KYC submitted successfully! Our team will review your documents.',
        haptic: false,
      );

      context.go(AppRoutes.profileKycPending);
    } catch (error) {
      if (!mounted) return;

      showPremiumSnackBar(
        context,
        CustomerErrorCopy.message(error),
        haptic: false,
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Nominee & Documents'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(
              'Almost done!',
              style: AppTypography.headingLG,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Add your nominee details and upload a document for verification.',
              style: AppTypography.uiBodyMD.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            
            // Nominee name
            Text('Nominee Name', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xs),
            InputField(
              controller: _nomineeNameController,
              placeholder: 'Enter nominee full name',
              placeholderIsExample: false,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nominee name is required';
                }
                if (value.trim().length < 2) {
                  return 'Name must be at least 2 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            
            // Relationship
            Text('Relationship', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xs),
            InputField(
              controller: _relationshipController,
              placeholder: 'e.g., Father, Mother, Spouse, Sibling',
              keyboardType: TextInputType.text,
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Relationship is required';
                }
                if (value.trim().length < 2) {
                  return 'Relationship must be at least 2 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            
            // Document type
            Text('Document Type', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<String>(
              value: _documentType,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.bgWhite,
                border: OutlineInputBorder(
                  borderSide: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'address_proof',
                  child: Text('Address Proof'),
                ),
                DropdownMenuItem(
                  value: 'identity_proof',
                  child: Text('Identity Proof'),
                ),
                DropdownMenuItem(
                  value: 'other',
                  child: Text('Other'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _documentType = value);
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            
            // Document upload
            Text('Upload Document', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Upload a clear photo of your document (JPG, PNG, or PDF, max 10MB)',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            
            GestureDetector(
              onTap: _isUploading ? null : _pickDocument,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.bgWhite,
                  border: Border.all(
                    color: _selectedDocument != null
                        ? AppColors.gold
                        : AppColors.border,
                    width: _selectedDocument != null ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _selectedDocument != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          _selectedDocument!,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 48,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Tap to upload document',
                            style: AppTypography.uiBodyMD.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            
            if (_selectedDocument != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: _isUploading ? null : () {
                  setState(() => _selectedDocument = null);
                },
                icon: const Icon(Icons.delete_outline, size: 20),
                label: const Text('Remove document'),
              ),
            ],
            
            const SizedBox(height: AppSpacing.xl),
            
            PrimaryButton(
              label: _isUploading ? 'Submitting...' : 'Submit for Review',
              isFullWidth: true,
              isDisabled: _isUploading,
              onTap: _isUploading ? null : _submit,
            ),
            
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your documents will be manually reviewed by our team. This usually takes 1-2 business days.',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
