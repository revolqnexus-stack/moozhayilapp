import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/colors.dart';
import 'monogram_pattern.dart';

/// Non-photo tile ground for showroom, category, occasion and banner tiles
/// when no real photography exists (release builds never show stock images).
///
/// Burgundy surface with the monogram texture and a small gold-light icon.
/// Callers overlay their own serif label on top, as they do over a photo.
class EditorialBrandSurface extends StatelessWidget {
  const EditorialBrandSurface({
    super.key,
    this.icon = LucideIcons.gem,
    this.iconAlignment = const Alignment(0.78, -0.72),
    this.iconSize = 22,
    this.tone = EditorialBrandSurfaceTone.burgundy,
  });

  final IconData? icon;
  final Alignment iconAlignment;
  final double iconSize;
  final EditorialBrandSurfaceTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      EditorialBrandSurfaceTone.burgundy => const [
        AppColors.brandBurgundy,
        AppColors.burgundyDeep,
      ],
      EditorialBrandSurfaceTone.ink => const [
        AppColors.ink,
        AppColors.burgundyDark,
      ],
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const MonogramPattern(opacity: 0.06),
          if (icon != null)
            Align(
              alignment: iconAlignment,
              child: Icon(
                icon,
                size: iconSize,
                color: AppColors.goldLight.withValues(alpha: 0.85),
              ),
            ),
        ],
      ),
    );
  }
}

enum EditorialBrandSurfaceTone { burgundy, ink }
