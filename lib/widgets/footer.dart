import 'package:flutter/material.dart';

import '../theme.dart';
import 'app_container.dart';
import 'tripsy_logo.dart';

class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    final isLg = Responsive.isLg(context);

    return Container(
      width: double.infinity,
      color: AppColors.foreground,
      padding: const EdgeInsets.only(top: 56, bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppContainer(
            child: isMd
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        flex: 5,
                        child: _BrandColumn(),
                      ),
                      SizedBox(width: isLg ? 80 : 48),
                      const Expanded(
                        flex: 7,
                        child: _FooterColumnsRow(),
                      ),
                    ],
                  )
                : const Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _BrandColumn(centered: true),
                      SizedBox(height: 36),
                      _FooterColumnsWrap(),
                    ],
                  ),
          ),
          const SizedBox(height: 44),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 24),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.white10)),
            ),
            child: AppContainer(
              child: Text(
                '© 2026 Tripsy.co. All rights reserved.',
                textAlign: isMd ? TextAlign.left : TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.33,
                  color: AppColors.white40,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandColumn extends StatelessWidget {
  const _BrandColumn({this.centered = false});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        crossAxisAlignment:
            centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TripsyLogo(size: 30, onDark: true),
              SizedBox(width: 10),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Tripsy',
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.background,
                      ),
                    ),
                    TextSpan(
                      text: '.',
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Platform perencana perjalanan terpersonalisasi untuk menjelajahi Indonesia dan dunia.',
            textAlign: centered ? TextAlign.center : TextAlign.left,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.white70,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: centered ? WrapAlignment.center : WrapAlignment.start,
            spacing: 10,
            runSpacing: 10,
            children: const [
              _SocialIconBadge(
                type: _SocialType.instagram,
                tooltip: 'Instagram',
              ),
              _SocialIconBadge(
                type: _SocialType.facebook,
                tooltip: 'Facebook',
              ),
              _SocialIconBadge(
                type: _SocialType.x,
                tooltip: 'X',
              ),
              _SocialIconBadge(
                type: _SocialType.youtube,
                tooltip: 'YouTube',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FooterSection {
  const _FooterSection({required this.title, required this.items});

  final String title;
  final List<_FooterLinkItem> items;
}

const _footerSections = <_FooterSection>[
  _FooterSection(
    title: 'Produk',
    items: [
      _FooterLinkItem(label: 'Beranda', route: '/'),
      _FooterLinkItem(label: 'Jelajahi', route: '/explore'),
      _FooterLinkItem(label: 'Itinerary', route: '/itinerary'),
    ],
  ),
  _FooterSection(
    title: 'Fitur',
    items: [
      _FooterLinkItem(label: 'Buat Rencana', route: '/itinerary/new'),
      _FooterLinkItem(label: 'AI Planner', route: '/itinerary/ai'),
      _FooterLinkItem(label: 'Profil', route: '/profile'),
    ],
  ),
  _FooterSection(
    title: 'Akun',
    items: [
      _FooterLinkItem(label: 'Masuk', route: '/auth'),
      _FooterLinkItem(
        label: 'Daftar',
        route: '/auth',
        arguments: {'mode': 'signup'},
      ),
    ],
  ),
];

class _FooterColumnsRow extends StatelessWidget {
  const _FooterColumnsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in _footerSections)
          Expanded(
            child: _FooterLinkColumn(
              title: section.title,
              items: section.items,
            ),
          ),
      ],
    );
  }
}

class _FooterColumnsWrap extends StatelessWidget {
  const _FooterColumnsWrap();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 36,
      runSpacing: 28,
      children: [
        for (final section in _footerSections)
          _FooterLinkColumn(
            title: section.title,
            items: section.items,
            centered: true,
          ),
      ],
    );
  }
}

class _FooterLinkColumn extends StatelessWidget {
  const _FooterLinkColumn({
    required this.title,
    required this.items,
    this.centered = false,
  });

  final String title;
  final List<_FooterLinkItem> items;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: centered ? TextAlign.center : TextAlign.left,
          style: const TextStyle(
            fontSize: 15,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.background,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 20,
          height: 2,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _FooterLink(item: items[i]),
        ],
      ],
    );
  }
}

class _FooterLinkItem {
  const _FooterLinkItem({
    required this.label,
    required this.route,
    this.arguments,
  });

  final String label;
  final String route;
  final Object? arguments;
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({required this.item});

  final _FooterLinkItem item;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pushNamed(
          widget.item.route,
          arguments: widget.item.arguments,
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: TextStyle(
            fontSize: 14,
            height: 1.43,
            color: _hovered ? AppColors.background : AppColors.white60,
          ),
          child: Text(
            widget.item.label,
            textAlign: TextAlign.left,
          ),
        ),
      ),
    );
  }
}

enum _SocialType { instagram, facebook, x, youtube }

class _SocialIconBadge extends StatelessWidget {
  const _SocialIconBadge({
    required this.type,
    required this.tooltip,
  });

  final _SocialType type;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.white10,
        ),
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CustomPaint(
              painter: _SocialIconPainter(
                type: type,
                color: AppColors.white80,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialIconPainter extends CustomPainter {
  const _SocialIconPainter({
    required this.type,
    required this.color,
  });

  final _SocialType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    switch (type) {
      case _SocialType.instagram:
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 2.5, 19, 19),
            const Radius.circular(5.5),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 12), 4.4, stroke);
        canvas.drawCircle(
          const Offset(17.5, 6.5),
          1.2,
          Paint()..color = color,
        );
      case _SocialType.facebook:
        final fill = Paint()..color = color;
        final path = Path()
          ..moveTo(15.2, 3.0)
          ..lineTo(13.0, 3.0)
          ..cubicTo(10.5, 3.0, 9.2, 4.4, 9.2, 6.9)
          ..lineTo(9.2, 9.5)
          ..lineTo(6.8, 9.5)
          ..lineTo(6.8, 12.8)
          ..lineTo(9.2, 12.8)
          ..lineTo(9.2, 21.0)
          ..lineTo(12.6, 21.0)
          ..lineTo(12.6, 12.8)
          ..lineTo(15.2, 12.8)
          ..lineTo(15.6, 9.5)
          ..lineTo(12.6, 9.5)
          ..lineTo(12.6, 7.2)
          ..cubicTo(12.6, 6.3, 13.0, 5.9, 14.0, 5.9)
          ..lineTo(15.6, 5.9)
          ..lineTo(15.6, 3.0)
          ..close();
        canvas.drawPath(path, fill);
      case _SocialType.x:
        final fill = Paint()..color = color;
        final path = Path()
          ..moveTo(18.2, 3.0)
          ..lineTo(21.0, 3.0)
          ..lineTo(14.8, 10.1)
          ..lineTo(22.0, 21.0)
          ..lineTo(16.4, 21.0)
          ..lineTo(11.9, 14.5)
          ..lineTo(6.9, 21.0)
          ..lineTo(4.0, 21.0)
          ..lineTo(10.6, 13.4)
          ..lineTo(3.7, 3.0)
          ..lineTo(9.5, 3.0)
          ..lineTo(13.5, 8.9)
          ..close();
        canvas.drawPath(path, fill);
      case _SocialType.youtube:
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.0, 5.0, 20.0, 14.0),
            const Radius.circular(4.0),
          ),
          stroke,
        );
        final play = Path()
          ..moveTo(10.0, 8.8)
          ..lineTo(16.2, 12.0)
          ..lineTo(10.0, 15.2)
          ..close();
        canvas.drawPath(play, Paint()..color = color);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SocialIconPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
