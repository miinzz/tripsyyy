import 'package:flutter/material.dart';

import '../models/explore_destination.dart';
import '../theme.dart';
import '../utils/formatters.dart';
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
      return LayoutBuilder(
        builder: (context, constraints) => Image.network(
          p,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          // Decode sesuai ukuran kartu, bukan resolusi asli gambar:
          // hemat memori dan scroll jadi lebih ringan.
          cacheWidth: decodeWidth(context, constraints),
          semanticLabel: semanticLabel,
          frameBuilder: fadeInFrame,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : _placeholder,
          errorBuilder: (context, error, stackTrace) => _placeholder,
        ),
      );
    }
    return AssetPhoto(p, semanticLabel: semanticLabel);
  }
}

/// Ukuran grid kartu destinasi, dipakai bersama oleh Beranda & Jelajahi
/// agar tampilannya seragam. HP: 2 kolom, tablet: 3, desktop: 4.
class ExploreGrid {
  static int columns(BuildContext context) => Responsive.isLg(context)
      ? 4
      : Responsive.isSm(context)
          ? 3
          : 2;

  static double spacing(BuildContext context) =>
      Responsive.isSm(context) ? 20 : 12;

  /// Rasio tinggi foto terhadap lebar kartu.
  static const double photoRatio = 0.8;

  /// Tinggi satu kartu untuk lebar grid [gridWidth]: foto + bagian info.
  /// Ikut membesar bila ukuran huruf sistem diperbesar (tidak overflow).
  static double extent(BuildContext context, double gridWidth) {
    final cols = columns(context);
    final cardWidth = (gridWidth - spacing(context) * (cols - 1)) / cols;
    final text = MediaQuery.textScalerOf(context).scale(1);
    return cardWidth * photoRatio + 24 + 8 + text * 58;
  }

  static SliverGridDelegate delegate(BuildContext context, double gridWidth) {
    final gap = spacing(context);
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns(context),
      mainAxisSpacing: gap,
      crossAxisSpacing: gap,
      mainAxisExtent: extent(context, gridWidth),
    );
  }
}

/// "Rp 50rb", "Rp 1,2jt" - ringkas untuk kartu.
String _shortRupiah(int v) {
  if (v >= 1000000) {
    final jt = v / 1000000;
    final txt = jt == jt.roundToDouble()
        ? jt.toStringAsFixed(0)
        : jt.toStringAsFixed(1).replaceAll('.', ',');
    return 'Rp ${txt}jt';
  }
  if (v >= 1000) return 'Rp ${(v / 1000).round()}rb';
  return formatRupiah(v);
}

/// "980", "1,2rb" - jumlah ulasan ringkas.
String _shortCount(int v) {
  if (v < 1000) return '$v';
  final rb = v / 1000;
  return '${rb.toStringAsFixed(rb >= 10 ? 0 : 1).replaceAll('.', ',')}rb';
}

/// Kartu destinasi (Beranda & Jelajahi): foto + kategori di atas, lalu
/// nama, lokasi, rating, dan perkiraan harga.
/// Ketuk kartu = buka halaman detail destinasi (`/explore/<slug>`).
class ExploreCard extends StatefulWidget {
  const ExploreCard({super.key, required this.destination});

  final ExploreDestination destination;

  @override
  State<ExploreCard> createState() => _ExploreCardState();
}

class _ExploreCardState extends State<ExploreCard> {
  bool _hover = false;

  void _openDetail() {
    Navigator.pushNamed(context, '/explore/${widget.destination.slug}');
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final hasRating = d.reviewCount > 0;

    return Semantics(
      button: true,
      label: d.title,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: _openDetail,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x14000000),
                  blurRadius: _hover ? 18 : 6,
                  offset: Offset(0, _hover ? 6 : 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ---- foto + kategori ----
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedScale(
                        scale: _hover ? 1.05 : 1.0,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOut,
                        child: ExplorePhoto(d.image, semanticLabel: d.title),
                      ),
                      if (d.category.isNotEmpty)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xE6FFFFFF),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              d.category,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                                color: AppColors.foreground,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // ---- info ----
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 13,
                            color: AppColors.mutedForeground,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              d.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                color: AppColors.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            hasRating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 16,
                            color: hasRating
                                ? const Color(0xFFF59E0B)
                                : AppColors.mutedForeground,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            flex: 3,
                            child: Text.rich(
                              hasRating
                                  ? TextSpan(
                                      text: d.rating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.foreground,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: ' (${_shortCount(d.reviewCount)})',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w400,
                                            color: AppColors.mutedForeground,
                                          ),
                                        ),
                                      ],
                                    )
                                  : const TextSpan(
                                      text: 'Baru',
                                      style: TextStyle(
                                        color: AppColors.mutedForeground,
                                      ),
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, height: 1.4),
                            ),
                          ),
                          if (d.priceEstimate > 0) ...[
                            const Spacer(),
                            const SizedBox(width: 6),
                            Flexible(
                              flex: 2,
                              child: Text(
                                _shortRupiah(d.priceEstimate),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
