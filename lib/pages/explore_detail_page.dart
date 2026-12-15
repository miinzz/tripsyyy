import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;
import 'package:url_launcher/url_launcher.dart';

import '../data/explore_repository.dart';
import '../data/explore_store.dart';
import '../main.dart' show supabase;
import '../models/explore_destination.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/bookmark_button.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/explore_card.dart';
import '../widgets/explore_state_views.dart';
import '../widgets/itinerary_common.dart' show BackLink;
import '../widgets/navbar.dart';

class ExploreDetailPage extends StatefulWidget {
  const ExploreDetailPage({super.key, required this.slug});

  final String slug;

  @override
  State<ExploreDetailPage> createState() => _ExploreDetailPageState();
}

class _ExploreDetailPageState extends State<ExploreDetailPage> {
  late String _title = ExploreDestination.titleFromSlug(widget.slug);
  late Future<ExploreDestination?> _future =
      ExploreStore.instance.detail(_title);

  @override
  void didUpdateWidget(covariant ExploreDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug) {
      _title = ExploreDestination.titleFromSlug(widget.slug);
      _future = ExploreStore.instance.detail(_title);
    }
  }

  void _retry() {
    setState(() => _future = ExploreStore.instance.detail(_title));
  }

  Widget _content() {
    return FutureBuilder<ExploreDestination?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          // Tampilkan data ringkas dari daftar selagi detail lengkap dimuat.
          final summary = ExploreStore.instance.summaryFor(_title);
          if (summary != null) {
            return _Body(destination: summary, loadingMore: true);
          }
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return SingleChildScrollView(
            child: ExploreLoadError(message: '${snap.error}', onRetry: _retry),
          );
        }
        final destination = snap.data;
        if (destination == null) return const _NotFound();
        return ListenableBuilder(
          listenable: ExploreStore.instance,
          builder: (context, _) {
            final latest =
                ExploreStore.instance.summaryFor(destination.title) ??
                    destination;
            return _Body(destination: latest);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const BottomMenuBar(current: '/explore'),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const SafeArea(
              bottom: false,
              child: SiteNavbar(activeRoute: '/explore'),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: _content(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_off_outlined,
              size: 48,
              color: AppColors.mutedForeground,
            ),
            const SizedBox(height: 12),
            const Text(
              'Destinasi tidak ditemukan',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy),
            ),
            const SizedBox(height: 6),
            const Text(
              'Artikel Wikipedia untuk destinasi ini tidak ditemukan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/explore'),
              child: const Text('Kembali ke Jelajahi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.destination, this.loadingMore = false});

  final ExploreDestination destination;

  /// Deskripsi lengkap & galeri masih dimuat.
  final bool loadingMore;

  Future<void> _openMapsLink(BuildContext context) async {
    final uri = Uri.tryParse(destination.effectiveMapsUrl);
    var launched = false;
    if (uri != null) {
      try {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
          webOnlyWindowName: '_blank',
        );
      } catch (_) {
        launched = false;
      }
    }
    if (launched) return;
    await Clipboard.setData(ClipboardData(text: destination.effectiveMapsUrl));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tidak bisa membuka Google Maps. Tautan "${destination.title}" disalin.',
        ),
      ),
    );
  }

  Future<void> _copyWikipediaLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: destination.wikipediaUrl));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tautan artikel Wikipedia disalin')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = destination;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BackLink(
                label: 'Kembali',
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacementNamed(context, '/explore');
                  }
                },
              ),
              const Spacer(),
              BookmarkButton(
                destination: d,
                style: BookmarkButtonStyle.outlined,
                loginRedirect: d.route,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GallerySlider(
            photos: [
              if (d.image.isNotEmpty) d.image,
              for (final p in d.photos)
                if (p != d.image) p,
            ],
            title: d.title,
          ),
          const SizedBox(height: 20),
          if (d.category.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.skyLight.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                d.categoryLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            d.title,
            style: serif(size: 32, weight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 6),
          Text(
            d.subtitleLabel,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                d.reviewCount > 0
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 20,
                color: d.reviewCount > 0
                    ? AppColors.star
                    : AppColors.mutedForeground,
              ),
              const SizedBox(width: 4),
              Text(
                d.reviewCount > 0
                    ? '${d.rating.toStringAsFixed(1)} (${formatNumber(d.reviewCount)} ulasan)'
                    : 'Belum ada ulasan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      d.reviewCount > 0 ? FontWeight.w600 : FontWeight.w400,
                  color: d.reviewCount > 0
                      ? AppColors.foreground
                      : AppColors.mutedForeground,
                ),
              ),
            ],
          ),
          if (loadingMore) ...[
            const SizedBox(height: 24),
            const LinearProgressIndicator(minHeight: 2),
          ],
          if (d.details.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Detail',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.muted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < d.details.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              d.details[i].label,
                              style: const TextStyle(
                                color: AppColors.mutedForeground,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: Text(
                              d.details[i].value,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _openMapsLink(context),
            icon: const Icon(Icons.map_outlined, size: 20),
            label: const Text('Buka di Google Maps'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (d.description.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Tentang Destinasi',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy),
            ),
            const SizedBox(height: 8),
            Text(
              d.description,
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ],
          const SizedBox(height: 24),
          _RatingSection(destination: d),
          if (d.wikipediaUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _copyWikipediaLink(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: AppColors.mutedForeground,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: 'Deskripsi & foto dari ',
                          children: [
                            TextSpan(
                              text: 'Wikipedia',
                              style: TextStyle(
                                color: AppColors.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            TextSpan(
                              text: ' (CC BY-SA). Ketuk untuk menyalin '
                                  'tautan artikel.',
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Galeri foto yang bisa digeser, dengan indikator titik di bawahnya.
class _GallerySlider extends StatefulWidget {
  const _GallerySlider({required this.photos, required this.title});

  final List<String> photos;
  final String title;

  @override
  State<_GallerySlider> createState() => _GallerySliderState();
}

class _GallerySliderState extends State<_GallerySlider> {
  static const _autoInterval = Duration(seconds: 4);

  final _controller = PageController();
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startAuto();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Geser otomatis tiap beberapa detik; diulang dari awal setelah
  /// pengguna menggeser/menekan tombol agar tidak langsung melompat.
  void _startAuto() {
    _timer?.cancel();
    _timer = Timer.periodic(_autoInterval, (_) => _go(1, fromUser: false));
  }

  void _go(int delta, {bool fromUser = true}) {
    final count = widget.photos.length;
    if (count < 2 || !_controller.hasClients) return;
    final target = (_index + delta) % count;
    final next = target < 0 ? target + count : target;
    _controller.animateToPage(
      next,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
    if (fromUser) _startAuto();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    if (photos.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: const AspectRatio(
          aspectRatio: 4 / 3,
          child: ColoredBox(color: AppColors.muted),
        ),
      );
    }
    final index = _index.clamp(0, photos.length - 1);

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Jeda auto-slide saat pengguna menyentuh/menggeser foto.
                Listener(
                  onPointerDown: (_) => _timer?.cancel(),
                  onPointerUp: (_) => _startAuto(),
                  onPointerCancel: (_) => _startAuto(),
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: photos.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => ExplorePhoto(
                      photos[i],
                      semanticLabel: '${widget.title} foto ${i + 1}',
                    ),
                  ),
                ),
                if (photos.length > 1) ...[
                  Positioned(
                    left: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _GalleryArrow(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Foto sebelumnya',
                        onTap: () => _go(-1),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _GalleryArrow(
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'Foto berikutnya',
                        onTap: () => _go(1),
                      ),
                    ),
                  ),
                ],
                if (photos.length > 1)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.foreground.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${index + 1}/${photos.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.background,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (photos.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < photos.length && i < 10; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == index ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == index ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _GalleryArrow extends StatelessWidget {
  const _GalleryArrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 26),
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        backgroundColor: Colors.white.withValues(alpha: 0.85),
        foregroundColor: AppColors.navy,
        elevation: 2,
        shadowColor: Colors.black26,
      ),
    );
  }
}

class _RatingSection extends StatefulWidget {
  const _RatingSection({required this.destination});

  final ExploreDestination destination;

  @override
  State<_RatingSection> createState() => _RatingSectionState();
}

class _RatingSectionState extends State<_RatingSection> {
  StreamSubscription<AuthState>? _authSub;
  String? _uid = supabase.auth.currentUser?.id;
  bool _loading = true;
  bool _loadError = false;
  int? _userRating;
  int _selected = 0;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _authSub = supabase.auth.onAuthStateChange.listen((state) {
      final nextUid = state.session?.user.id;
      if (nextUid != _uid && mounted) {
        _uid = nextUid;
        _loadUserRating();
      }
    });
    _loadUserRating();
  }

  @override
  void didUpdateWidget(covariant _RatingSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destination.pageId != widget.destination.pageId) {
      _selected = 0;
      _submitError = null;
      _loadUserRating();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _loadUserRating() async {
    final uid = _uid;
    final pageId = widget.destination.pageId;
    if (uid == null || pageId <= 0) {
      setState(() {
        _loading = false;
        _loadError = false;
        _userRating = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _loadError = false;
    });

    try {
      final rating = await placeRatingsRepository.fetchUserRating(pageId);
      if (!mounted || uid != _uid || pageId != widget.destination.pageId) {
        return;
      }
      setState(() {
        _userRating = rating;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || uid != _uid || pageId != widget.destination.pageId) {
        return;
      }
      setState(() {
        _loading = false;
        _loadError = true;
      });
    }
  }

  Future<void> _submit() async {
    if (_selected < 1 || _submitting) return;
    final pageId = widget.destination.pageId;
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      await placeRatingsRepository.submitRating(
        pageId: pageId,
        title: widget.destination.title,
        rating: _selected,
      );
      await ExploreStore.instance.refreshRating(pageId);
      if (!mounted) return;
      setState(() {
        _userRating = _selected;
        _submitting = false;
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Terima kasih atas rating Anda!')),
      );
    } on AlreadyRatedException {
      final existing = await placeRatingsRepository.fetchUserRating(pageId);
      await ExploreStore.instance.refreshRating(pageId);
      if (!mounted) return;
      setState(() {
        _userRating = existing ?? _selected;
        _submitting = false;
      });
      messenger.showSnackBar(
        const SnackBar(
          content:
              Text('Anda sudah pernah memberi rating untuk destinasi ini.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_uid == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Beri Rating Destinasi',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.navy),
          ),
          const SizedBox(height: 4),
          const Text(
            'Masuk ke akun Anda untuk memberikan rating tempat wisata ini.',
            style: TextStyle(fontSize: 13, color: AppColors.mutedForeground),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pushNamed(
              '/auth',
              arguments: {'redirect': widget.destination.route},
            ),
            child: const Text('Masuk untuk memberi rating'),
          ),
        ],
      );
    }

    if (_loading) {
      return const Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text(
            'Memeriksa status rating...',
            style: TextStyle(fontSize: 13, color: AppColors.mutedForeground),
          ),
        ],
      );
    }

    if (_loadError) {
      return Row(
        children: [
          const Expanded(
            child: Text(
              'Gagal memeriksa status rating.',
              style: TextStyle(fontSize: 13, color: AppColors.mutedForeground),
            ),
          ),
          TextButton(
            onPressed: _loadUserRating,
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }

    final given = _userRating;
    if (given != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Rating Anda',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Sudah memberi rating',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  star <= given
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 24,
                  color: star <= given
                      ? AppColors.star
                      : AppColors.mutedForeground,
                ),
              const SizedBox(width: 8),
              Text(
                '$given / 5',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Rating yang sudah dikirim tidak dapat diubah.',
            style: TextStyle(fontSize: 12, color: AppColors.mutedForeground),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Beri Rating Destinasi',
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.navy),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pilih 1–5 bintang. Rating hanya dapat diberikan satu kali.',
          style: TextStyle(fontSize: 13, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                tooltip: '$star bintang',
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                          _selected = star;
                          _submitError = null;
                        }),
                icon: Icon(
                  star <= _selected
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 28,
                  color: star <= _selected
                      ? AppColors.star
                      : AppColors.mutedForeground,
                ),
              ),
            if (_selected > 0) ...[
              const SizedBox(width: 8),
              Text(
                '$_selected / 5',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        if (_submitError != null) ...[
          const SizedBox(height: 6),
          Text(
            _submitError!,
            style: const TextStyle(fontSize: 13, color: AppColors.destructive),
          ),
        ],
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _selected == 0 || _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Kirim Rating'),
        ),
      ],
    );
  }
}
