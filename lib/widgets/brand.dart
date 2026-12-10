// Brand mark: the app icon in the same shape as on the phone's home
// screen. Ties the icon to the app (sign-in, maintenance, settings).

import 'package:flutter/material.dart';

class AppIconMark extends StatelessWidget {
  const AppIconMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      // Corner radius like iOS icons (≈ 22.5% of the side).
      borderRadius: BorderRadius.circular(size * 0.225),
      child: Image.asset(
        'assets/logo/k1tool-icon.png',
        width: size,
        height: size,
        // The image is 256 px; no point decoding it larger than needed on screen.
        cacheWidth: (size * 3).round(),
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
