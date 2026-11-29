import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/explore_destination.dart';
import '../theme.dart';
import 'asset_photo.dart';

/// Gambar kartu: URL (`http...`) dimuat dari jaringan, selain itu dari aset.
/// Kosong / gagal dimuat = placeholder.
class ExplorePhoto extends StatelessWidget {
  const ExplorePhoto(this.path, {super.key, this.semanticLabel});

  final String path;
  final String? semanticLabel;

  static const _placeholder = ColoredBox(
    color: Color(0xFF334155),
    child: Center(
      child: Icon(Icons.image_outlined, color: Color(0x4DFFFFFF), size: 48),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = path.trim();
    if (p.isEmpty) return _placeholder;
    if (p.startsWith('http')) {
      return Image.network(
        p,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        semanticLabel: semanticLabel,
        errorBuilder: (context, error, stackTrace) => _placeholder,
      );
    }
    return AssetPhoto(p, semanticLabel: semanticLabel);
  }
}

/// Kartu destinasi menu Jelajahi (tampilan sama dengan kartu di beranda).
/// Ketuk kartu = salin tautan Google Maps.
class ExploreCard extends StatefulWidget {
  const ExploreCard({super.key, required this.destination});

  final ExploreDestination destination;

  @override
  State<ExploreCard> createState() => _ExploreCardState();
}

class _ExploreCardState extends State<ExploreCard> {
  bool _hover = false;

  Future<void> _copyLink() async {
    final d = widget.destination;
    await Clipboard.setData(ClipboardData(text: d.effectiveMapsUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tautan Google Maps "${d.title}" disalin')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: _copyLink,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedScale(
                scale: _hover ? 1.05 : 1.0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                child: ExplorePhoto(d.image, semanticLabel: d.title),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [AppColors.black70, AppColors.transparentBlack],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.category,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.43,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        d.title,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.56,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        d.subtitle,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.43,
                          color: AppColors.white80,
                        ),
                      ),
                    ],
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