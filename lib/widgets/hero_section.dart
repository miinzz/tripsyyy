import 'package:flutter/material.dart';

import '../theme.dart';
import 'asset_photo.dart';

class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isMd = Responsive.isMd(context);
    final isLg = Responsive.isLg(context);

    return ClipRect(
      child: Stack(
        children: [
          const Positioned.fill(
            child: AssetPhoto(
              'https://i.ibb.co.com/DfBV597h/beranda-welcome-image.jpg',
              semanticLabel: 'Pemandangan tebing dan pantai Indonesia',
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    AppColors.black60,
                    AppColors.black30,
                    AppColors.transparentBlack,
                  ],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [AppColors.black50, AppColors.transparentBlack],
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: screenHeight),
            child: Align(
              alignment: isMd ? Alignment.bottomCenter : Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMd ? 40 : 24,
                      isMd ? 120 : 104,
                      isMd ? 40 : 24,
                      isMd ? 104 : 64,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: isMd
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        Text(
                          'TRIPSY TRAVEL PLANNER',
                          textAlign: isMd ? TextAlign.left : TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.2,
                            color: AppColors.white80,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: Text(
                            isMd
                                ? 'A better way to\nplan your next trip.'
                                : 'A better way to\nplan your next trip.',
                            textAlign: isMd ? TextAlign.left : TextAlign.center,
                            style: TextStyle(
                              fontSize: isLg ? 64 : (isMd ? 52 : 36),
                              height: 1.08,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.3,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Text(
                            'Discover destinations, build personalized itineraries, and plan every journey around your interests, time, and budget.',
                            textAlign: isMd ? TextAlign.left : TextAlign.center,
                            style: TextStyle(
                              fontSize: isMd ? 16.5 : 15,
                              height: 1.6,
                              fontWeight: FontWeight.w400,
                              color: AppColors.white80,
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        _PrimaryPillCta(
                          label: 'Plan Your Trip',
                          onTap: () =>
                              Navigator.of(context).pushNamed('/itinerary'),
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

class _PrimaryPillCta extends StatefulWidget {
  const _PrimaryPillCta({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_PrimaryPillCta> createState() => _PrimaryPillCtaState();
}

class _PrimaryPillCtaState extends State<_PrimaryPillCta> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 15),
          decoration: BoxDecoration(
            color: _hovered
                ? Color.lerp(AppColors.primary, Colors.black, 0.12)
                : AppColors.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: _hovered ? 0.45 : 0.3),
                blurRadius: _hovered ? 22 : 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: const TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
