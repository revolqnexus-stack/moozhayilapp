import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/config/dev_preview.dart';
import '../../../core/models/kyc_status.dart';
import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'profile_provider.dart';

part 'kyc_provider.g.dart';

class PanVerificationResult {
  const PanVerificationResult({
    required this.referenceId,
    required this.valid,
    required this.panStatus,
    required this.message,
    required this.panMasked,
    required this.nameMismatch,
    this.registeredName,
    this.nameMatchResult,
  });

  factory PanVerificationResult.fromJson(Map<String, dynamic> json) {
    return PanVerificationResult(
      referenceId: json['reference_id'] as String? ?? '',
      valid: json['valid'] as bool? ?? false,
      registeredName: json['registered_name'] as String?,
      panStatus: json['pan_status'] as String? ?? '',
      nameMatchResult: json['name_match_result'] as String?,
      message: json['message'] as String? ?? '',
      panMasked: json['pan_masked'] as String? ?? '',
      nameMismatch: json['name_mismatch'] as bool? ?? false,
    );
  }

  final String referenceId;
  final bool valid;
  final String? registeredName;
  final String panStatus;
  final String? nameMatchResult;
  final String message;
  final String panMasked;
  final bool nameMismatch;
}

class KycRepository {
  const KycRepository(this._apiService);

  final ApiService _apiService;

  Future<KycStatusResponse> status() async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/kyc/status',
      );
      return KycStatusResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AadhaarOtpSession> sendAadhaarOtp(String aadhaarNumber) async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/kyc/aadhaar/send-otp',
        data: {'aadhaar_number': aadhaarNumber},
      );
      return AadhaarOtpSession.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> verifyAadhaarOtp({
    required String sessionId,
    required String otp,
  }) async {
    try {
      await _apiService.client.post<Map<String, dynamic>>(
        '/kyc/aadhaar/verify',
        data: {'session_id': sessionId, 'otp': otp},
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<PanVerificationResult> verifyPan({
    required String panNumber,
    required String name,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ApiException(
        'Name is required for PAN verification',
        statusCode: 400,
      );
    }

    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/kyc/pan/verify',
        data: {'pan_number': panNumber, 'name': trimmedName},
      );
      return PanVerificationResult.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<BankVerifyResponse> verifyBankAccount(
    String accountNumber, {
    required String ifsc,
    String? name,
  }) async {
    final trimmedName = name?.trim();
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/kyc/bank/verify',
        data: {
          'account_number': accountNumber,
          'ifsc': ifsc,
          if (trimmedName != null && trimmedName.isNotEmpty)
            'name': trimmedName,
        },
      );
      return BankVerifyResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> uploadSelfie(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'selfie': await MultipartFile.fromFile(
          filePath,
          filename: 'selfie.jpg',
        ),
      });
      await _apiService.client.post<Map<String, dynamic>>(
        '/kyc/selfie',
        data: formData,
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<KycSubmitResponse> submit() async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/kyc/submit',
        data: {},
      );
      return KycSubmitResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

@riverpod
KycRepository kycRepository(Ref ref) {
  return KycRepository(ref.watch(apiServiceProvider));
}

@riverpod
Future<KycStatusResponse> kycStatus(Ref ref) async {
  final userId = watchSignedInUserId(ref);
  if (userId == null) {
    return const KycStatusResponse(kycStatus: 'not_started');
  }

  if (DevPreview.enabled && userId == DevPreview.previewUser.id) {
    return KycStatusResponse(
      kycStatus: ref.read(authControllerProvider).value!.user!.kycStatus,
    );
  }

  return ref.watch(kycRepositoryProvider).status();
}

// keepAlive: screens only `ref.read` this notifier, so an auto-dispose
// provider was torn down mid-request and `ref.invalidate` then threw.
@Riverpod(keepAlive: true)
class KycFlowActions extends _$KycFlowActions {
  String? _aadhaarSessionId;

  @override
  FutureOr<void> build() {}

  String? get aadhaarSessionId => _aadhaarSessionId;

  Future<AadhaarOtpSession> sendAadhaarOtp(String aadhaarNumber) async {
    final session = await ref
        .read(kycRepositoryProvider)
        .sendAadhaarOtp(aadhaarNumber);
    _aadhaarSessionId = session.sessionId;
    ref.invalidate(kycStatusProvider);
    return session;
  }

  Future<void> verifyAadhaarOtp(String otp) async {
    final sessionId = _aadhaarSessionId;
    if (sessionId == null) {
      throw const ApiException('Aadhaar session expired. Please resend OTP.');
    }

    await ref
        .read(kycRepositoryProvider)
        .verifyAadhaarOtp(sessionId: sessionId, otp: otp);
    ref.invalidate(kycStatusProvider);
  }

  Future<PanVerificationResult> verifyPan({
    required String panNumber,
    required String name,
  }) async {
    final result = await ref
        .read(kycRepositoryProvider)
        .verifyPan(panNumber: panNumber, name: name);
    ref.invalidate(kycStatusProvider);
    // PAN verification completes KYC on the server; refresh the cached user
    // so Scheme / checkout screens see the new status without a restart.
    await ref.read(authControllerProvider.notifier).refreshMe();
    return result;
  }

  Future<BankVerifyResponse> verifyBankAccount(
    String accountNumber, {
    required String ifsc,
    String? name,
  }) async {
    final result = await ref
        .read(kycRepositoryProvider)
        .verifyBankAccount(accountNumber, ifsc: ifsc, name: name);
    ref.invalidate(kycStatusProvider);
    return result;
  }

  Future<void> uploadSelfie(String filePath) async {
    await ref.read(kycRepositoryProvider).uploadSelfie(filePath);
    ref.invalidate(kycStatusProvider);
  }

  Future<KycSubmitResponse> submit() async {
    final result = await ref.read(kycRepositoryProvider).submit();
    ref.invalidate(kycStatusProvider);
    ref.invalidate(profileUserProvider);
    await ref.read(authControllerProvider.notifier).refreshMe();
    return result;
  }

  Future<Map<String, String>> generateDocumentUploadUrl({
    required String contentType,
    required int fileSizeBytes,
  }) async {
    try {
      final response = await ref
          .read(apiServiceProvider)
          .client
          .post<Map<String, dynamic>>(
            '/kyc/document/upload-url',
            data: {
              'content_type': contentType,
              'file_size_bytes': fileSizeBytes,
            },
          );
      return {
        'upload_url': response.data!['upload_url'] as String,
        's3_key': response.data!['s3_key'] as String,
      };
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  /// Sends the document to the API, which stores it. Returns its storage key.
  Future<String> uploadDocument({
    required String filePath,
    required String contentType,
  }) async {
    final extension = switch (contentType) {
      'image/png' => 'png',
      'application/pdf' => 'pdf',
      _ => 'jpg',
    };
    try {
      final formData = FormData.fromMap({
        'document': await MultipartFile.fromFile(
          filePath,
          filename: 'document.$extension',
          contentType: DioMediaType.parse(contentType),
        ),
      });
      final response = await ref
          .read(apiServiceProvider)
          .client
          .post<Map<String, dynamic>>(
            '/kyc/document',
            data: formData,
            options: Options(
              sendTimeout: const Duration(seconds: 90),
              receiveTimeout: const Duration(seconds: 60),
            ),
          );
      return response.data!['s3_key'] as String;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> submitWithNominee({
    required String nomineeName,
    required String nomineeRelationship,
    required String additionalDocumentS3Key,
    required String additionalDocumentType,
  }) async {
    try {
      await ref
          .read(apiServiceProvider)
          .client
          .post<Map<String, dynamic>>(
            '/kyc/submit-with-nominee',
            data: {
              'nominee_name': nomineeName,
              'nominee_relationship': nomineeRelationship,
              'additional_document_s3_key': additionalDocumentS3Key,
              'additional_document_type': additionalDocumentType,
            },
          );
      ref.invalidate(kycStatusProvider);
      ref.invalidate(profileUserProvider);
      await ref.read(authControllerProvider.notifier).refreshMe();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
