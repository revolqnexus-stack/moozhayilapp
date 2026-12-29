import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/select_pill_row.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/progress/linear_progress_bar.dart';
import '../../../components/surfaces/menu_group.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/kyc_thresholds.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../goals/widgets/keyboard_aware_bottom_bar.dart';
import '../providers/kyc_provider.dart';
import '../widgets/kyc_step_header.dart';

/// Server limit for the supporting document (POST /kyc/document).
const _maxDocumentBytes = 10 * 1024 * 1024;

const _relationships = [
  (value: 'Spouse', label: 'Spouse'),
  (value: 'Son', label: 'Son'),
  (value: 'Daughter', label: 'Daughter'),
  (value: 'Father', label: 'Father'),
  (value: 'Mother', label: 'Mother'),
  (value: 'Brother', label: 'Brother'),
  (value: 'Sister', label: 'Sister'),
  (value: 'Other', label: 'Other'),
];

const _documentTypes = [
  (value: 'address_proof', label: 'Address proof'),
  (value: 'identity_proof', label: 'Identity proof'),
  (value: 'other', label: 'Other'),
];

class KycNomineeScreen extends ConsumerStatefulWidget {
  const KycNomineeScreen({super.key, this.returnRoute});

  /// Where the customer started KYC; passed on to the pending screen.
  final String? returnRoute;

  @override
  ConsumerState<KycNomineeScreen> createState() => _KycNomineeScreenState();
}

class _KycNomineeScreenState extends ConsumerState<KycNomineeScreen> {
  var _nomineeName = '';
  var _relationship = '';
  var _otherRelationship = '';
  var _documentType = 'address_proof';
  File? _selectedDocument;

  String? _nameError;
  String? _relationshipError;
  String? _documentError;
  bool _documentNeedsSettings = false;
  String? _submitError;

  bool _isUploading = false;
  double? _uploadProgress;

  String get _relationshipValue =>
      _relationship == 'Other' ? _otherRelationship.trim() : _relationship;

  Future<void> _pickDocument() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: MenuGroup(
            children: [
              MenuRow(
                icon: AppIcons.camera,
                title: 'Take a photo',
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
              MenuRow(
                icon: AppIcons.image,
                title: 'Choose from gallery',
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;

    setState(() {
      _documentError = null;
      _documentNeedsSettings = false;
    });

    try {
      final image = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;

      final file = File(image.path);
      final bytes = await file.length();
      if (!mounted) return;
      if (bytes > _maxDocumentBytes) {
        setState(() {
          _selectedDocument = null;
          _documentError =
              'This photo is larger than 10 MB. Please choose a smaller one.';
        });
        return;
      }
      setState(() => _selectedDocument = file);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final denied =
          error.code == 'camera_access_denied' ||
          error.code == 'photo_access_denied' ||
          error.code == 'camera_access_restricted' ||
          error.code == 'photo_access_restricted';
      setState(() {
        _documentNeedsSettings = denied;
        _documentError = denied
            ? (source == ImageSource.camera
                  ? 'Moozhayil does not have access to your camera.'
                  : 'Moozhayil does not have access to your photos.')
            : 'We couldn\u2019t open that photo. Please try another one.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _documentError =
            'We couldn\u2019t open that photo. Please try another one.';
      });
    }
  }

  Future<void> _openSettings() async {
    final opened = await launchUrl(Uri.parse('app-settings:'));
    if (!opened && mounted) {
      showPremiumSnackBar(
        context,
        'Open Settings, then allow access for Moozhayil.',
        haptic: false,
      );
    }
  }

  bool _validate() {
    final name = _nomineeName.trim();
    String? nameError;
    if (name.isEmpty) {
      nameError = 'Enter your nominee\u2019s full name';
    } else if (name.length < 2) {
      nameError = 'Name must be at least 2 characters';
    }

    String? relationshipError;
    if (_relationship.isEmpty) {
      relationshipError = 'Choose how your nominee is related to you';
    } else if (_relationship == 'Other' && _relationshipValue.length < 2) {
      relationshipError = 'Tell us the relationship, e.g. Grandson';
    }

    final documentError = _selectedDocument == null
        ? 'Add a photo of your document'
        : _documentError;

    setState(() {
      _nameError = nameError;
      _relationshipError = relationshipError;
      _documentError = documentError;
      _submitError = null;
    });
    return nameError == null &&
        relationshipError == null &&
        documentError == null;
  }

  Future<void> _submit() async {
    if (_isUploading || !_validate()) return;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });

    try {
      final path = _selectedDocument!.path.toLowerCase();
      final contentType = path.endsWith('.png') ? 'image/png' : 'image/jpeg';

      final actions = ref.read(kycFlowActionsProvider.notifier);
      final s3Key = await actions.uploadDocument(
        filePath: _selectedDocument!.path,
        contentType: contentType,
        onProgress: (fraction) {
          if (mounted) setState(() => _uploadProgress = fraction);
        },
      );
      if (mounted) setState(() => _uploadProgress = null);

      await actions.submitWithNominee(
        nomineeName: _nomineeName.trim(),
        nomineeRelationship: _relationshipValue,
        additionalDocumentS3Key: s3Key,
        additionalDocumentType: _documentType,
      );

      if (!mounted) return;
      showPremiumSnackBar(
        context,
        'Submitted. We will let you know once it is reviewed.',
        haptic: false,
      );
      context.go(
        AppRoutes.kycStep(
          AppRoutes.profileKycPending,
          returnRoute: widget.returnRoute,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitError = CustomerErrorCopy.message(error));
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadProgress = null;
        });
      }
    }
  }

  String get _ctaLabel {
    final progress = _uploadProgress;
    if (_isUploading && progress != null) {
      return 'Uploading ${(progress * 100).round()}%';
    }
    return 'Submit for review';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _uploadProgress;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Nominee & document'),
      bottomNavigationBar: KeyboardAwareBottomBar(
        top: _isUploading && progress != null
            ? LinearProgressBar(percent: (progress * 100).round(), height: 4)
            : null,
        child: PrimaryButton(
          label: _ctaLabel,
          isFullWidth: true,
          isLoading: _isUploading && progress == null,
          isDisabled: _isUploading,
          onTap: _submit,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KycStepHeader(
              step: KycStep.nominee,
              title: 'Add your nominee',
              subtitle:
                  'Your nominee is the person who can claim your saved gold '
                  'if you are unable to. Then add one supporting document.',
            ),
            const SizedBox(height: AppSpacing.xl),

            AppTextInput(
              label: 'Nominee full name',
              placeholder: 'As on their ID',
              placeholderIsExample: false,
              value: _nomineeName,
              errorText: _nameError,
              maxLength: 255,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              enabled: !_isUploading,
              onChanged: (value) => setState(() {
                _nomineeName = value;
                _nameError = null;
              }),
            ),
            const SizedBox(height: AppSpacing.lg),

            Text('Relationship to you', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xs),
            SelectPillRow(
              options: _relationships,
              selected: _relationship,
              onSelected: (value) {
                if (_isUploading) return;
                setState(() {
                  _relationship = value;
                  _relationshipError = null;
                });
              },
            ),
            if (_relationship == 'Other') ...[
              const SizedBox(height: AppSpacing.sm),
              AppTextInput(
                label: 'Relationship',
                placeholder: 'Grandson',
                value: _otherRelationship,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                enabled: !_isUploading,
                onChanged: (value) => setState(() {
                  _otherRelationship = value;
                  _relationshipError = null;
                }),
              ),
            ],
            if (_relationshipError != null) ...[
              const SizedBox(height: AppSpacing.xs),
              _InlineError(message: _relationshipError!),
            ],
            const SizedBox(height: AppSpacing.xl),

            Text('Document type', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xs),
            SelectPillRow(
              options: _documentTypes,
              selected: _documentType,
              onSelected: (value) {
                if (_isUploading) return;
                setState(() => _documentType = value);
              },
            ),
            const SizedBox(height: AppSpacing.lg),

            Text('Document photo', style: AppTypography.uiLabel),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'A clear photo of your document, JPG or PNG, up to 10 MB.',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _DocumentPicker(
              document: _selectedDocument,
              hasError: _documentError != null,
              onTap: _isUploading ? null : _pickDocument,
            ),
            if (_documentError != null) ...[
              const SizedBox(height: AppSpacing.xs),
              _InlineError(
                message: _documentNeedsSettings
                    ? '$_documentError ${Platform.isIOS ? 'Allow access in Settings, then try again.' : 'Allow it in Settings > Apps > Moozhayil > Permissions, then try again.'}'
                    : _documentError!,
              ),
              if (_documentNeedsSettings && Platform.isIOS)
                Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: 'Open Settings',
                    icon: AppIcons.settings,
                    onTap: _openSettings,
                  ),
                ),
            ],
            if (_selectedDocument != null && !_isUploading)
              Align(
                alignment: Alignment.centerLeft,
                child: GhostButton(
                  label: 'Remove photo',
                  icon: AppIcons.trash,
                  onTap: () => setState(() => _selectedDocument = null),
                ),
              ),

            const SizedBox(height: AppSpacing.lg),
            Text(
              'Our team reviews your details by hand. '
              '${CustomerCopy.kycPendingReviewSla(KycThresholds.estimatedReviewMinutes)}',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: AppSpacing.md),
              _InlineError(message: _submitError!),
            ],
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _DocumentPicker extends StatelessWidget {
  const _DocumentPicker({
    required this.document,
    required this.hasError,
    required this.onTap,
  });

  final File? document;
  final bool hasError;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? AppColors.error
        : document != null
        ? AppColors.gold
        : AppColors.border;

    return Semantics(
      button: true,
      label: document == null ? 'Add document photo' : 'Change document photo',
      child: Material(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: borderColor,
                width: document != null || hasError ? 2 : 1,
              ),
            ),
            child: document != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Image.file(
                      document!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        AppIcons.camera,
                        size: 32,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Tap to add a photo',
                        style: AppTypography.uiBodyMD.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(AppIcons.alert, size: 14, color: AppColors.error),
          ),
          const SizedBox(width: AppSpacing.xxs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.uiBodySM.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
