import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/spacing.dart';
import '../constants/typography.dart';
import '../../components/icons/app_icons.dart';

/// Graceful fallback when a widget subtree throws in release builds.
///
/// [ErrorWidget.builder] replaces whatever subtree failed, which may be a
/// whole screen or a small tile. Below [_compactBreakpoint] in either
/// dimension it renders a single-row compact variant so it never overflows.
class AppErrorWidget extends StatelessWidget {
  const AppErrorWidget({super.key, required this.details});

  final FlutterErrorDetails details;

  static const double _compactBreakpoint = 200;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxHeight < _compactBreakpoint ||
              constraints.maxWidth < _compactBreakpoint;
          return compact ? _buildCompact() : _buildFull();
        },
      ),
    );
  }

  Widget _buildCompact() {
    return Semantics(
      label: 'Something went wrong',
      excludeSemantics: true,
      child: ClipRect(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  AppIcons.alertCircle,
                  size: 16,
                  color: AppColors.gold,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    'Couldn’t load',
                    style: AppTypography.uiCaption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFull() {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.alertCircle, size: 48, color: AppColors.gold),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Something went wrong',
                style: AppTypography.headingMD.copyWith(
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'We\'ve noted the issue. Please restart the app and try again.',
                style: AppTypography.uiBodyMD.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
