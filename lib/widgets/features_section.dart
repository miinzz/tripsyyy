import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'app_container.dart';
import 'responsive_grid.dart';

enum _FeatureIconType { locationPin, foldedMap, groupSync }

class _Feature {
  const _Feature({
    required this.iconType,
    required this.title,
    required this.description,
  });

  final _FeatureIconType iconType;
  final String title;
  final String description;
}

const _features = <_Feature>[
  _Feature(
    iconType: _FeatureIconType.locationPin,
    title: 'Personal Picks',
    description: 'Temukan tempat wisata sesuai minat.',
  ),
  _Feature(
    iconType: _FeatureIconType.foldedMap,
    title: 'Smart Itenerary',
    description: 'Susun rencana perjalanan sesuai preferensi dan waktu.',
  ),
  _Feature(
    iconType: _FeatureIconType.groupSync,
    title: 'Travel Sync',
    description: 'Bagikan rencana perjalanan dengan teman atau keluarga.',
  ),
];

class FeaturesSection extends StatelessWidget {
  const FeaturesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    final isLg = Responsive.isLg(context);
    final columns = isLg
        ? 3
        : Responsive.isSm(context)
            ? 2
            : 1;
    final horizontalInset = isLg ? 48.0 : (isMd ? 28.0 : 8.0);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.skyLight.withValues(alpha: 0.28),
            AppColors.skyLight.withValues(alpha: 0.08),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 40,
            left: -80,
            child: _AmbientGlow(
              size: 300,
              color: AppColors.sky.withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            bottom: 20,
            right: -60,
            child: _AmbientGlow(
              size: 320,
              color: AppColors.sky.withValues(alpha: 0.14),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: isMd ? 96 : 56),
            child: AppContainer(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalInset),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Column(
                      crossAxisAlignment: isMd
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        if (isMd)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Text(
                                  'Semua yang\nKamu Butuhkan',
                                  textAlign: TextAlign.left,
                                  style: serif(
                                    size: 48,
                                    weight: FontWeight.w800,
                                    height: 1.08,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 48),
                              const Expanded(
                                flex: 4,
                                child: Text(
                                  'Tripsy hadir untuk membuat perjalanan lebih mudah direncanakan.',
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontSize: 16,
                                    height: 1.6,
                                    color: AppColors.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          Text(
                            'Semua yang Kamu Butuhkan',
                            textAlign: TextAlign.center,
                            style: serif(
                              size: 30,
                              weight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tripsy hadir untuk membuat perjalanan lebih mudah direncanakan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.55,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ],
                        SizedBox(height: isMd ? 56 : 36),
                        ResponsiveGrid(
                          columns: columns,
                          gap: 24,
                          children: [
                            for (final f in _features) _FeatureCard(feature: f),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatefulWidget {
  const _FeatureCard({required this.feature});

  final _Feature feature;

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.foreground.withValues(
                alpha: _hovered ? 0.08 : 0.04,
              ),
              blurRadius: _hovered ? 28 : 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(
                  alpha: _hovered ? 0.82 : 0.68,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _hovered
                      ? AppColors.primary.withValues(alpha: 0.35)
                      : AppColors.background.withValues(alpha: 0.85),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isMd
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: CustomPaint(
                      painter: _FeatureLineIconPainter(
                        type: widget.feature.iconType,
                        strokeColor: _hovered
                            ? AppColors.primary.withValues(alpha: 0.75)
                            : AppColors.mutedForeground.withValues(alpha: 0.75),
                        accentColor: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.feature.title,
                    textAlign: isMd ? TextAlign.left : TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: AppColors.foreground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.feature.description,
                    textAlign: isMd ? TextAlign.left : TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureLineIconPainter extends CustomPainter {
  const _FeatureLineIconPainter({
    required this.type,
    required this.strokeColor,
    required this.accentColor,
  });

  final _FeatureIconType type;
  final Color strokeColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final line = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accent = Paint()
      ..color = accentColor.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final softFill = Paint()
      ..color = accentColor.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    switch (type) {
      case _FeatureIconType.locationPin:
        final pinPath = Path()
          ..moveTo(w * 0.5, h * 0.84)
          ..cubicTo(
            w * 0.5,
            h * 0.84,
            w * 0.2,
            h * 0.56,
            w * 0.2,
            h * 0.38,
          )
          ..arcToPoint(
            Offset(w * 0.8, h * 0.38),
            radius: Radius.circular(w * 0.3),
          )
          ..cubicTo(
            w * 0.8,
            h * 0.56,
            w * 0.5,
            h * 0.84,
            w * 0.5,
            h * 0.84,
          )
          ..close();
        canvas.drawPath(pinPath, softFill);
        canvas.drawPath(pinPath, line);
        canvas.drawCircle(Offset(w * 0.5, h * 0.38), w * 0.11, accent);
        // Subtle ground ellipse
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.88),
            width: w * 0.44,
            height: h * 0.1,
          ),
          0,
          math.pi,
          false,
          line,
        );

      case _FeatureIconType.foldedMap:
        final mapPath = Path()
          ..moveTo(w * 0.12, h * 0.24)
          ..lineTo(w * 0.37, h * 0.16)
          ..lineTo(w * 0.63, h * 0.26)
          ..lineTo(w * 0.88, h * 0.18)
          ..lineTo(w * 0.88, h * 0.76)
          ..lineTo(w * 0.63, h * 0.84)
          ..lineTo(w * 0.37, h * 0.74)
          ..lineTo(w * 0.12, h * 0.82)
          ..close();
        canvas.drawPath(mapPath, softFill);
        canvas.drawPath(mapPath, line);
        // Fold creases
        canvas.drawLine(
          Offset(w * 0.37, h * 0.16),
          Offset(w * 0.37, h * 0.74),
          line,
        );
        canvas.drawLine(
          Offset(w * 0.63, h * 0.26),
          Offset(w * 0.63, h * 0.84),
          line,
        );
        // Route path across the map
        final routePath = Path()
          ..moveTo(w * 0.24, h * 0.6)
          ..quadraticBezierTo(w * 0.46, h * 0.36, w * 0.74, h * 0.44);
        canvas.drawPath(routePath, accent);
        canvas.drawCircle(
          Offset(w * 0.24, h * 0.6),
          2.6,
          Paint()..color = accentColor,
        );
        canvas.drawCircle(
          Offset(w * 0.74, h * 0.44),
          2.6,
          Paint()..color = accentColor,
        );

      case _FeatureIconType.groupSync:
        // Primary person (front left)
        canvas.drawCircle(Offset(w * 0.36, h * 0.34), w * 0.13, softFill);
        canvas.drawCircle(Offset(w * 0.36, h * 0.34), w * 0.13, line);
        final frontBody = Path()
          ..moveTo(w * 0.14, h * 0.78)
          ..cubicTo(
            w * 0.14,
            h * 0.58,
            w * 0.58,
            h * 0.58,
            w * 0.58,
            h * 0.78,
          );
        canvas.drawPath(frontBody, line);

        // Second person (right)
        canvas.drawCircle(Offset(w * 0.66, h * 0.38), w * 0.11, softFill);
        canvas.drawCircle(Offset(w * 0.66, h * 0.38), w * 0.11, accent);
        final secondBody = Path()
          ..moveTo(w * 0.56, h * 0.78)
          ..cubicTo(
            w * 0.58,
            h * 0.62,
            w * 0.86,
            h * 0.62,
            w * 0.86,
            h * 0.78,
          );
        canvas.drawPath(secondBody, accent);

        // Subtle sync arc connecting them above
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.51, h * 0.26),
            width: w * 0.36,
            height: h * 0.22,
          ),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          accent,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _FeatureLineIconPainter oldDelegate) =>
      oldDelegate.type != type ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.accentColor != accentColor;
}
