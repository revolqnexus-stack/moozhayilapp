import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/legal_urls.dart';
import '../../core/constants/showroom_contact.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/routing/app_routes.dart';
import '../../core/utils/contact_launcher.dart';
import 'monogram_pattern.dart';

/// Deep-burgundy brand footer: wordmark over a monogram texture, then the
/// real showroom contact details, working shop links, and legal links.
class EditorialFooter extends StatelessWidget {
  const EditorialFooter({super.key});

  Future<void> _launch(
    BuildContext context,
    Future<bool> Function() run,
  ) async {
    final ok = await run();
    if (!ok && context.mounted) ContactLauncher.showLaunchError(context);
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.cream.withValues(alpha: 0.82);

    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.burgundyDark)),
        const MonogramPattern(opacity: 0.05),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPaddingLG,
            AppSpacing.x3l,
            AppSpacing.screenPaddingLG,
            AppSpacing.x3l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Moozhayil',
                style: AppTypography.displayLG.copyWith(
                  fontSize: 44,
                  color: AppColors.cream,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'GOLD & DIAMONDS · SINCE 1969',
                style: AppTypography.uiMicro.copyWith(
                  color: AppColors.goldLight,
                  letterSpacing: 11 * 0.3,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const _FooterTitle('Visit & contact'),
              Text(
                '${ShowroomContact.name}, ${ShowroomContact.cityLine}',
                style: AppTypography.uiCaption.copyWith(color: muted),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                ShowroomContact.hoursLine,
                style: AppTypography.uiCaption.copyWith(color: muted),
              ),
              const SizedBox(height: AppSpacing.xs),
              _FooterLink(
                icon: LucideIcons.phone,
                label: ShowroomContact.phoneDisplay,
                semanticsLabel: 'Call ${ShowroomContact.phoneDisplay}',
                onTap: () => _launch(context, ContactLauncher.callShowroom),
              ),
              _FooterLink(
                icon: LucideIcons.messageCircle,
                label: 'WhatsApp us',
                onTap: () => _launch(
                  context,
                  () => ContactLauncher.openWhatsApp(
                    message: 'Hello Moozhayil, I have a question.',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _FooterTitle('Shop'),
              _FooterLink(
                label: 'Shop online',
                onTap: () => context.go(AppRoutes.shop),
              ),
              _FooterLink(
                label: 'Gold savings plans',
                onTap: () => context.go(AppRoutes.goldenWish),
              ),
              _FooterLink(
                label: 'Store locator',
                onTap: () => context.push(AppRoutes.storeLocator),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _LegalLink(label: 'Terms', url: LegalUrls.terms),
                  Text(
                    '·',
                    style: AppTypography.uiCaption.copyWith(
                      color: AppColors.cream.withValues(alpha: 0.6),
                    ),
                  ),
                  _LegalLink(label: 'Privacy', url: LegalUrls.privacy),
                  Text(
                    '·',
                    style: AppTypography.uiCaption.copyWith(
                      color: AppColors.cream.withValues(alpha: 0.6),
                    ),
                  ),
                  _LegalLink(
                    label: 'Accessibility',
                    url: LegalUrls.accessibility,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FooterTitle extends StatelessWidget {
  const _FooterTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.buttonLabelSM.copyWith(
          color: AppColors.goldLight,
          letterSpacing: 11 * 0.24,
        ),
      ),
    );
  }
}

/// Tappable footer row with a 48dp minimum hit area.
class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.label,
    required this.onTap,
    this.icon,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.cream.withValues(alpha: 0.92);
    return Semantics(
      button: true,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: AppColors.goldLight),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.uiBodySM.copyWith(
                    color: color,
                    decoration: TextDecoration.underline,
                    decorationColor: color.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.url});

  final String label;
  final String url;

  Future<void> _open() async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: InkWell(
        onTap: _open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.cream.withValues(alpha: 0.82),
                decoration: TextDecoration.underline,
                decorationColor: AppColors.cream.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
