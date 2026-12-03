import 'package:flutter/material.dart';

import '../theme.dart';

class TripsyLogo extends StatelessWidget {
  const TripsyLogo({super.key, required this.size, this.onDark = false});

  final double size;
  final bool onDark;

  static const _removeLightBackground = ColorFilter.matrix([
    1, 0, 0, 0, 0,
    0, 1, 0, 0, 0,
    0, 0, 1, 0, 0,
    -0.844, -0.844, -0.844, 0, 625.6,
  ]);

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext c, Object e, StackTrace? s) =>
        Icon(Icons.location_on, size: size, color: AppColors.primary);

    if (onDark) {
      return Image.asset(
        'assets/images/Tripsy_Logo_Putih.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: 'Logo Tripsy',
        errorBuilder: fallback,
      );
    }

    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: Transform.scale(
          scale: 1.45,
          child: ColorFiltered(
            colorFilter: _removeLightBackground,
            child: Image.asset(
              'assets/images/Logo_Tripsy.jpeg',
              fit: BoxFit.contain,
              semanticLabel: 'Logo Tripsy',
              errorBuilder: fallback,
            ),
          ),
        ),
      ),
    );
  }
}
