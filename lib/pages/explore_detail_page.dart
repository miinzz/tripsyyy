import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/explore_store.dart';
import '../models/explore_destination.dart';
import '../theme.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/explore_card.dart';
import '../widgets/explore_state_views.dart';
import '../widgets/navbar.dart';

/// Rute `/explore/<slug>` - halaman detail satu destinasi.
/// Datanya dari database (lewat ExploreStore), dicari berdasarkan slug.
class ExploreDetailPage extends StatefulWidget {
  const ExploreDetailPage({super.key, required this.slug});

  final String slug;

  @override
  State<ExploreDetailPage> createState() => _ExploreDetailPageState();
}

class _ExploreDetailPageState extends State<ExploreDetailPage> {
  @override
  void initState() {
    super.initState();
    ExploreStore.instance.load();
  }

  Widget _content() {
    final store = ExploreStore.instance;
    if (!store.isLoaded && store.error != null) {
      return SingleChildScrollView(
        child: ExploreLoadError(
          message: store.error!,
          onRetry: () => store.load(force: true),
        ),
      );
    }
    if (!store.isLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final destination = store.bySlug(widget.slug);
    if (destination == null) return const _NotFound();
    return _Body(destination: destination);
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
                child: ListenableBuilder(
                  listenable: ExploreStore.instance,
                  builder: (context, _) => _content(),
                ),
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
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Destinasi yang kamu cari tidak tersedia atau sudah dihapus.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pushReplacementNamed(context, '/explore'),
              child: const Text('Kembali ke Jelajahi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.destination});

  final ExploreDestination destination;

  Future<void> _copyMapsLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: destination.effectiveMapsUrl));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tautan Google Maps "${destination.title}" disalin'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = destination;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/explore');
              }
            },
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Kembali'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              foregroundColor: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ExplorePhoto(d.image, semanticLabel: d.title),
            ),
          ),
          const SizedBox(height: 20),
          if (d.category.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                d.category,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            d.title,
            style: serif(size: 32, weight: FontWeight.w700, height: 1.2),
          ),
          if (d.subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              d.subtitle,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _copyMapsLink(context),
            icon: const Icon(Icons.map_outlined, size: 18),
            label: const Text('Salin Tautan Google Maps'),
          ),
          if (d.description.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Tentang Destinasi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              d.description,
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ],
          if (d.details.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Detail',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
                    if (i > 0) const Divider(height: 1, color: AppColors.border),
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
                              style: const TextStyle(fontWeight: FontWeight.w600),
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
          if (d.photos.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Galeri',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: d.photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 4 / 3,
              ),
              itemBuilder: (context, index) => ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ExplorePhoto(
                  d.photos[index],
                  semanticLabel: '${d.title} foto ${index + 1}',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
