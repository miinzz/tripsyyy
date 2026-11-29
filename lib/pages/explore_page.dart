import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/explore_store.dart';
import '../models/explore_destination.dart';
import '../theme.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/explore_card.dart';
import '../widgets/explore_state_views.dart';
import '../widgets/footer.dart';
import '../widgets/lazy_load.dart';
import '../widgets/navbar.dart';

/// Rute `/explore` - galeri kartu destinasi dari database (Supabase).
/// Tarik layar ke bawah untuk memuat ulang.
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  @override
  void initState() {
    super.initState();
    ExploreStore.instance.load();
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
            child: RefreshIndicator(
              onRefresh: () => ExploreStore.instance.load(force: true),
              child: ListenableBuilder(
                listenable: ExploreStore.instance,
                builder: (context, _) => const _ExploreSection(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreSection extends StatelessWidget {
  const _ExploreSection();

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    final columns = Responsive.isLg(context)
        ? 4
        : Responsive.isSm(context)
        ? 2
        : 1;

    // Padding kiri-kanan setara AppContainer (lebar maksimal, rata tengah),
    // karena grid sekarang berupa sliver agar bisa di-render secara lazy.
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = Responsive.containerMaxWidth(screenWidth);
    final sidePadding = math.max(0.0, (screenWidth - maxWidth) / 2) + 16;
    final verticalPadding = isMd ? 96.0 : 48.0;

    final store = ExploreStore.instance;
    final items = store.isLoaded ? store.items : const <ExploreDestination>[];

    // Status memuat / error / kosong ditampilkan di bawah judul.
    Widget? status;
    if (!store.isLoaded && store.error != null) {
      status = ExploreLoadError(
        message: store.error!,
        onRetry: () => store.load(force: true),
      );
    } else if (!store.isLoaded) {
      status = const ExploreLoading();
    } else if (items.isEmpty) {
      status = const Text(
        'Belum ada destinasi.',
        style: TextStyle(color: AppColors.mutedForeground),
      );
    }

    return LazyLoadScrollView(
      // Agar tarik-untuk-memuat-ulang (RefreshIndicator) tetap berfungsi.
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      // Kelipatan jumlah kolom supaya baris grid selalu penuh.
      pageSize: columns * 3,
      builder: (context, visible) => [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            verticalPadding,
            sidePadding,
            48,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'JELAJAHI',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.43,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Temukan Destinasi',
                  style: serif(
                    size: isMd ? 48 : 30,
                    weight: FontWeight.w800,
                    height: isMd ? 1.0 : 1.2,
                  ),
                ),
                if (status != null) ...[const SizedBox(height: 48), status],
              ],
            ),
          ),
        ),
        // Kartu (dan gambarnya) baru dibuat saat mendekati layar.
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 20,
              crossAxisSpacing: 20,
              childAspectRatio: 3 / 4,
            ),
            itemCount: visible,
            itemBuilder: (context, i) => ExploreCard(
              key: ValueKey(items[i].slug),
              destination: items[i],
            ),
          ),
        ),
      ],
      trailingSlivers: [
        SliverToBoxAdapter(child: SizedBox(height: verticalPadding)),
        const SliverToBoxAdapter(child: SiteFooter()),
      ],
    );
  }
}
