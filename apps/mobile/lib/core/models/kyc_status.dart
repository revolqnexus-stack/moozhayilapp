// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'kyc_status.freezed.dart';
part 'kyc_status.g.dart';

/// KYC is PAN + nominee. `aadhaar_verified`, `bank_verified` and
/// `selfie_verified` are legacy fields some API versions still send; they are
/// parsed tolerantly and not shown anywhere in the app.
@freezed
abstract class KycStatusResponse with _$KycStatusResponse {
  const factory KycStatusResponse({
    @JsonKey(name: 'kyc_status') required String kycStatus,
    @JsonKey(name: 'aadhaar_verified') @Default(false) bool aadhaarVerified,
    @JsonKey(name: 'pan_verified') @Default(false) bool panVerified,
    @JsonKey(name: 'bank_verified') @Default(false) bool bankVerified,
    @JsonKey(name: 'selfie_verified') @Default(false) bool selfieVerified,
    @JsonKey(name: 'submitted_at') String? submittedAt,
    @JsonKey(name: 'rejection_reason') String? rejectionReason,
    @JsonKey(name: 'resubmission_allowed_at') String? resubmissionAllowedAt,
  }) = _KycStatusResponse;

  factory KycStatusResponse.fromJson(Map<String, dynamic> json) =>
      _$KycStatusResponseFromJson(json);
}

/// Legacy (Aadhaar OTP is no longer part of KYC). Unused; kept only so the
/// generated code stays valid until the next build_runner clean-up.
@freezed
abstract class AadhaarOtpSession with _$AadhaarOtpSession {
  const factory AadhaarOtpSession({
    @JsonKey(name: 'session_id') required String sessionId,
    @JsonKey(name: 'expires_in_seconds') required int expiresInSeconds,
  }) = _AadhaarOtpSession;

  factory AadhaarOtpSession.fromJson(Map<String, dynamic> json) =>
      _$AadhaarOtpSessionFromJson(json);
}

class PanVerifyResponse {
  const PanVerifyResponse({
    required this.verified,
    this.referenceId,
    this.panStatus,
    this.nameMatchResult,
    this.nameOnPanMasked,
    this.message,
    this.panType,
  });

  final bool verified;
  final String? referenceId;
  final String? panStatus;
  final String? nameMatchResult;
  final String? nameOnPanMasked;
  final String? message;
  final String? panType;

  factory PanVerifyResponse.fromJson(Map<String, dynamic> json) {
    return PanVerifyResponse(
      verified: json['verified'] as bool? ?? false,
      referenceId: json['reference_id'] as String?,
      panStatus: json['pan_status'] as String?,
      nameMatchResult: json['name_match_result'] as String?,
      nameOnPanMasked: json['name_on_pan_masked'] as String?,
      message: json['message'] as String?,
      panType: json['pan_type'] as String?,
    );
  }

  bool get isNameMismatch {
    final result = nameMatchResult?.toUpperCase();
    return result != null && result.isNotEmpty && result != 'MATCH';
  }
}

@freezed
abstract class KycSubmitResponse with _$KycSubmitResponse {
  const factory KycSubmitResponse({
    @JsonKey(name: 'kyc_status') required String kycStatus,
    @JsonKey(name: 'estimated_completion') required String estimatedCompletion,
  }) = _KycSubmitResponse;

  factory KycSubmitResponse.fromJson(Map<String, dynamic> json) =>
      _$KycSubmitResponseFromJson(json);
}
