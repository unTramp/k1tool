// Coin logo with a fallback.
// Presentational components: display only; inputs are ready-made
// strings and numbers, no mining logic.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wallet/core/links.dart';
import 'package:wallet/style/theme.dart';

class CoinAvatar extends StatelessWidget {
  const CoinAvatar({super.key, required this.poolId, this.size = 32});

  final String poolId;
  final double size;

  /// Disabled in tests: there's no network or image file cache there.
  static bool loadNetworkImages = true;

  @override
  Widget build(BuildContext context) {
    final fallback = _Initials(poolId: poolId, size: size);
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: loadNetworkImages
            ? CachedNetworkImage(
                imageUrl: AppLinks.coinImageUrl(poolId),
                fit: BoxFit.cover,
                // One decode size for all places (up to 36 pt × 3):
                // source logos are larger, and memory and frames aren't free.
                memCacheWidth: 108,
                fadeInDuration: AppMotion.standard,
                fadeOutDuration: AppMotion.standard,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              )
            : fallback,
      ),
    );
  }
}

/// A circle with the coin's first letter, while the logo loads or if there is none.
class _Initials extends StatelessWidget {
  const _Initials({required this.poolId, required this.size});

  final String poolId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      color: palette.elevated,
      alignment: Alignment.center,
      child: Text(
        poolId.isEmpty ? '?' : poolId[0].toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}
