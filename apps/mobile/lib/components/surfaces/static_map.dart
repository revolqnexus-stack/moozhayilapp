import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/typography.dart';
import '../icons/app_icons.dart';

/// Lightweight map preview: 3×3 OpenStreetMap tiles centred on a point with
/// a maroon pin. No map SDK or API key needed; tap to open full maps.
class StaticMap extends StatelessWidget {
  const StaticMap({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 160,
    this.zoom = 15,
    this.onTap,
  });

  final double latitude;
  final double longitude;
  final double height;
  final int zoom;
  final VoidCallback? onTap;

  static const _tile = 256.0;

  @override
  Widget build(BuildContext context) {
    final n = math.pow(2, zoom).toDouble();
    final xTile = (longitude + 180) / 360 * n;
    final latRad = latitude * math.pi / 180;
    final yTile =
        (1 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) /
        2 *
        n;
    final tx = xTile.floor();
    final ty = yTile.floor();
    // Point position inside the 3×3 grid (centre tile is index 1).
    final px = (1 + (xTile - tx)) * _tile;
    final py = (1 + (yTile - ty)) * _tile;

    return Semantics(
      label: onTap != null ? 'Map. Tap to open directions.' : 'Map',
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (context, c) {
                final left = c.maxWidth / 2 - px;
                final top = height / 2 - py;
                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: AppColors.pearl),
                    ),
                    for (var dx = -1; dx <= 1; dx++)
                      for (var dy = -1; dy <= 1; dy++)
                        Positioned(
                          left: left + (dx + 1) * _tile,
                          top: top + (dy + 1) * _tile,
                          width: _tile,
                          height: _tile,
                          child: CachedNetworkImage(
                            imageUrl:
                                'https://tile.openstreetmap.org/$zoom/${tx + dx}/${ty + dy}.png',
                            httpHeaders: const {
                              'User-Agent': 'MoozhayilApp/1.0 (store locator)',
                            },
                            fadeInDuration: const Duration(milliseconds: 200),
                            errorWidget: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                    Positioned(
                      left: c.maxWidth / 2 - 16,
                      top: height / 2 - 32,
                      child: const Icon(
                        AppIcons.mapPin,
                        size: 32,
                        color: AppColors.brandBurgundy,
                        shadows: [
                          Shadow(color: Color(0x55000000), blurRadius: 6),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 4,
                      bottom: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        color: const Color(0xCCFFFFFF),
                        child: Text(
                          '\u00a9 OpenStreetMap contributors',
                          style: AppTypography.uiCaption.copyWith(fontSize: 10),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
