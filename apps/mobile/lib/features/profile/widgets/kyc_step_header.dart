import 'package:flutter/material.dart';

import '../../../core/models/kyc_status.dart';
import '../../../core/routing/app_routes.dart';
import '../../goals/widgets/goal_enrollment_step_header.dart';
import '../../goals/widgets/installment_ledger_section.dart'
    show formatIstInstant;

/// KYC is two steps: PAN, then nominee details with one supporting document.
enum KycStep { pan, nominee }

/// "STEP 1 OF 2 · PAN" header, same look as Scheme enrolment.
class KycStepHeader extends StatelessWidget {
  const KycStepHeader({
    super.key,
    required this.step,
    required this.title,
    this.subtitle,
  });

  final KycStep step;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return StepProgressHeader(
      stepIndex: step == KycStep.pan ? 1 : 2,
      totalSteps: 2,
      stepName: step == KycStep.pan ? 'PAN' : 'Nominee',
      title: title,
      subtitle: subtitle,
    );
  }
}

/// First incomplete step for a customer who has started KYC: PAN until it is
/// verified, then nominee. Keeps [returnRoute] so the flow can send them back.
String kycResumeRoute(KycStatusResponse kyc, {String? returnRoute}) {
  return AppRoutes.kycStep(
    kyc.panVerified ? AppRoutes.profileKycNominee : AppRoutes.profileKycPan,
    returnRoute: returnRoute,
  );
}

/// When a rejected customer may resubmit, or null if they can already.
DateTime? kycResubmissionLockedUntil(KycStatusResponse kyc) {
  final raw = kyc.resubmissionAllowedAt;
  if (raw == null) return null;
  final at = DateTime.tryParse(raw);
  if (at == null || !at.isAfter(DateTime.now())) return null;
  return at;
}

/// "2 Jan 2027, 10:30 am IST" for an ISO instant from the API.
String formatKycInstant(String iso) => formatIstInstant(iso);
