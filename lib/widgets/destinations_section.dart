import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/explore_store.dart';
import '../models/explore_destination.dart';
import '../theme.dart';
import 'app_container.dart';
import 'explore_card.dart';
import 'explore_state_views.dart';

/// Bagian "Destinasi Favorit" di Beranda dengan tampilan carousel bertumpuk
/// yang responsif untuk web maupun mobile.
class DestinationsSection extends StatefulWidget {
  const DestinationsSection({super.key});

  @override
  State<DestinationsSection> createState() => _DestinationsSectionState();
}

class _DestinationsSectionState extends State<DestinationsSection> {
  int _activeIndex = 0;
  PageController? _mobileController;
  int _mobileControllerCount = 0;

  @override
  void initState() {
    super.initState();
    ExploreStore.instance.load();
  }

  @override
  void dispose() {
    _mobileController?.dispose();
    super.dispose();
  }

  void _stepIndex(int delta, int length) {
    if (length <= 1) return;
    setState(() {
      _activeIndex = (_activeIndex + delta + length) % length;
    });
    if (_mobileController != null && _mobileController!.hasClients) {
      _mobileController!.animateToPage(
        _activeIndex,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _selectIndex(int index) {
    setState(() => _activeIndex = index);
  }

  PageController _ensureMobileController(int count) {
    if (_mobileController == null || _mobileControllerCount != count) {
      _mobileController?.dispose();
      final initial = count > 0 ? _activeIndex.clamp(0, count - 1) : 0;
      _mobileController = PageController(
        viewportFraction: 0.78,
        initialPage: initial,
      );
      _mobileControllerCount = count;
    }
    return _mobileController!;
  }

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    final isLg = Responsive.isLg(context);

    return Container(
      width: double.infinity,
      color: AppColors.background,
      padding: EdgeInsets.symmetric(vertical: isMd ? 88 : 48),
      child: Column(
        children: [
          AppContainer(
            child: Column(
              children: [
                Text.rich(
                  TextSpan(
                    style: serif(
                      size: isLg ? 48 : (isMd ? 40 : 30),
                      weight: FontWeight.w700,
                      height: 1.15,
                    ),
                    children: const [
                      TextSpan(text: 'Temukan '),
                      TextSpan(
                        text: 'Destinasi\n',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                      TextSpan(
                        text: 'Paling ',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                      TextSpan(
                        text: 'Favorit',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          SizedBox(height: isMd ? 48 : 28),
          ListenableBuilder(
            listenable: ExploreStore.instance,
            builder: (context, _) {
              final store = ExploreStore.instance;
              if (!store.isLoaded && store.error != null) {
                return AppContainer(
                  child: ExploreLoadError(
                    message: store.error!,
                    onRetry: () => store.load(force: true),
                  ),
                );
              }

              final items = store.featured;
              final loading = !store.isLoaded;
              final count = loading ? 5 : items.length;
              final safeIndex = count > 0 ? _activeIndex % count : 0;

              if (!loading && items.isEmpty) {
                return const SizedBox.shrink();
              }

              return Column(
                children: [
                  if (isMd)
                    _DesktopStackedCarousel(
                      items: items,
                      loading: loading,
                      activeIndex: safeIndex,
                      showFive: isLg,
                      onSelect: _selectIndex,
                      onSwipe: (delta) => _stepIndex(delta, count),
                    )
                  else
                    _MobileSwipeCarousel(
                      items: items,
                      loading: loading,
                      controller: _ensureMobileController(count),
                      onPageChanged: _selectIndex,
                    ),
                  SizedBox(height: isMd ? 40 : 28),
                  _CarouselControls(
                    onPrev: () => _stepIndex(-1, count),
                    onNext: () => _stepIndex(1, count),
                    onViewMore: () =>
                        Navigator.of(context).pushNamed('/explore'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DesktopStackedCarousel extends StatelessWidget {
  const _DesktopStackedCarousel({
    required this.items,
    required this.loading,
    required this.activeIndex,
    required this.showFive,
    required this.onSelect,
    required this.onSwipe,
  });

  final List<ExploreDestination> items;
  final bool loading;
  final int activeIndex;
  final bool showFive;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onSwipe;

  @override
  Widget build(BuildContext context) {
    final total = loading ? 5 : items.length;
    final maxOffset = showFive && total >= 5 ? 2 : (total >= 3 ? 1 : 0);

    // Paint outer cards first so the center card (offset == 0) sits on top.
    final offsets = <int>[
      for (var d = maxOffset; d >= 1; d--) ...[-d, d],
      0,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.clamp(600.0, 1180.0);
        final cardWidth = showFive
            ? (maxW * 0.255).clamp(220.0, 280.0)
            : (maxW * 0.34).clamp(220.0, 270.0);
        final cardHeight = cardWidth * 1.38;
        final stepX = cardWidth * (showFive ? 0.72 : 0.78);

        return GestureDetector(
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -250) onSwipe(1);
            if (v > 250) onSwipe(-1);
          },
          child: Center(
            child: SizedBox(
              width: maxW,
              height: cardHeight + 24,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  for (final offset in offsets)
                    _buildLayeredCard(
                      context: context,
                      offset: offset,
                      total: total,
                      cardWidth: cardWidth,
                      cardHeight: cardHeight,
                      stepX: stepX,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLayeredCard({
    required BuildContext context,
    required int offset,
    required int total,
    required double cardWidth,
    required double cardHeight,
    required double stepX,
  }) {
    final index = (activeIndex + offset + total) % total;
    final abs = offset.abs();
    final scale = abs == 0 ? 1.0 : (abs == 1 ? 0.87 : 0.75);
    final dx = offset * stepX;

    return AnimatedPositioned(
      key: ValueKey('slot_$offset'),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      left: 0,
      right: 0,
      top: 8,
      child: Center(
        child: Transform.translate(
          offset: Offset(dx, 0),
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            child: SizedBox(
              width: cardWidth,
              height: cardHeight,
              child: loading
                  ? const _CarouselCardSkeleton()
                  : _ShowcaseDestinationCard(
                      destination: items[index],
                      isCenter: abs == 0,
                      onTap: abs == 0
                          ? () => Navigator.of(context)
                              .pushNamed(items[index].route)
                          : () => onSelect(index),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileSwipeCarousel extends StatelessWidget {
  const _MobileSwipeCarousel({
    required this.items,
    required this.loading,
    required this.controller,
    required this.onPageChanged,
  });

  final List<ExploreDestination> items;
  final bool loading;
  final PageController controller;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final count = loading ? 3 : items.length;
    final width = MediaQuery.of(context).size.width;
    final cardHeight = (width * 0.78 * 1.32).clamp(320.0, 410.0);

    return SizedBox(
      height: cardHeight,
      child: PageView.builder(
        controller: controller,
        itemCount: count,
        onPageChanged: onPageChanged,
        itemBuilder: (context, i) => AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            var scale = 1.0;
            if (controller.position.haveDimensions) {
              final page = controller.page ?? controller.initialPage.toDouble();
              final diff = (page - i).abs().clamp(0.0, 1.0);
              scale = 1.0 - (diff * 0.1);
            }
            return Center(
              child: Transform.scale(
                scale: scale,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: child,
                ),
              ),
            );
          },
          child: loading
              ? const _CarouselCardSkeleton()
              : _ShowcaseDestinationCard(
                  destination: items[i],
                  isCenter: true,
                  onTap: () => Navigator.of(context).pushNamed(items[i].route),
                ),
        ),
      ),
    );
  }
}

class _ShowcaseDestinationCard extends StatefulWidget {
  const _ShowcaseDestinationCard({
    required this.destination,
    required this.isCenter,
    required this.onTap,
  });

  final ExploreDestination destination;
  final bool isCenter;
  final VoidCallback onTap;

  @override
  State<_ShowcaseDestinationCard> createState() =>
      _ShowcaseDestinationCardState();
}

class _ShowcaseDestinationCardState extends State<_ShowcaseDestinationCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final hasRating = d.reviewCount > 0;
    final badgeText = hasRating
        ? '★ ${d.rating.toStringAsFixed(1)}'
        : (d.categoryLabel.isNotEmpty ? d.categoryLabel : 'Populer');

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.foreground.withValues(
                  alpha: widget.isCenter ? (_hovered ? 0.28 : 0.22) : 0.12,
                ),
                blurRadius: widget.isCenter ? 32 : 18,
                offset: Offset(0, widget.isCenter ? 16 : 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedScale(
                  scale: _hovered && widget.isCenter ? 1.04 : 1.0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  child: ExplorePhoto(d.image, semanticLabel: d.title),
                ),
                // Bottom gradient scrim for legible white text.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.32, 0.65, 1.0],
                      colors: [
                        AppColors.transparentBlack,
                        Color(0x880F172A),
                        Color(0xEB0F172A),
                      ],
                    ),
                  ),
                ),
                if (!widget.isCenter)
                  ColoredBox(
                    color: AppColors.foreground.withValues(alpha: 0.16),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              d.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.25,
                                fontWeight: FontWeight.w700,
                                color: AppColors.background,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.foreground.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.white10),
                            ),
                            child: Text(
                              badgeText,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.background,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        d.subtitleLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.white80,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (d.categoryLabel.isNotEmpty)
                            _CardChip(label: d.categoryLabel),
                          _CardChip(
                            label: hasRating
                                ? '${d.reviewCount} ulasan'
                                : 'Destinasi',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Jelajahi',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.foreground,
                              ),
                            ),
                          ),
                        ),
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

class _CardChip extends StatelessWidget {
  const _CardChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.white10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.white80,
        ),
      ),
    );
  }
}

class _CarouselControls extends StatelessWidget {
  const _CarouselControls({
    required this.onPrev,
    required this.onNext,
    required this.onViewMore,
  });

  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onViewMore;

  @override
  Widget build(BuildContext context) {
    return AppContainer(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _CircleArrowButton(
            icon: Icons.arrow_back,
            tooltip: 'Sebelumnya',
            onTap: onPrev,
          ),
          const SizedBox(width: 20),
          Flexible(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onViewMore,
                child: const Text(
                  'Lihat Semua Destinasi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.foreground,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          _CircleArrowButton(
            icon: Icons.arrow_forward,
            tooltip: 'Berikutnya',
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _CircleArrowButton extends StatefulWidget {
  const _CircleArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_CircleArrowButton> createState() => _CircleArrowButtonState();
}

class _CircleArrowButtonState extends State<_CircleArrowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _hovered ? AppColors.primary : AppColors.background,
              border: Border.all(
                color: _hovered ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Icon(
              widget.icon,
              size: 18,
              color: _hovered ? AppColors.background : AppColors.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kerangka kartu selagi data Wikipedia dimuat.
class _CarouselCardSkeleton extends StatelessWidget {
  const _CarouselCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 140,
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 190,
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}
