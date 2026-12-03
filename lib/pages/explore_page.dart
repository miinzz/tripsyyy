import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/explore_destinations.dart';
import '../data/explore_store.dart';
import '../theme.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/explore_card.dart';
import '../widgets/explore_state_views.dart';
import '../widgets/footer.dart';
import '../widgets/lazy_load.dart';
import '../widgets/navbar.dart';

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
              child: const _ExploreSection(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreSection extends StatefulWidget {
  const _ExploreSection();

  @override
  State<_ExploreSection> createState() => _ExploreSectionState();
}

class _ExploreSectionState extends State<_ExploreSection> {
  late final _search = TextEditingController(text: ExploreStore.instance.query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    ExploreStore.instance.setQuery('');
    FocusScope.of(context).unfocus();
  }

  // Didengarkan DI SINI (bukan di luar dengan `const _ExploreSection()`):
  // widget const tidak pernah di-rebuild, sehingga status memuat
  // pencarian tidak pernah hilang meski hasilnya sudah datang.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ExploreStore.instance,
        builder: (context, _) => _buildSection(context),
      );

  Widget _buildSection(BuildContext context) {
    final isMd = Responsive.isMd(context);
    final columns = ExploreGrid.columns(context);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = Responsive.containerMaxWidth(screenWidth);
    final sidePadding = math.max(0.0, (screenWidth - maxWidth) / 2) + 16;
    final verticalPadding = isMd ? 96.0 : 28.0;

    final store = ExploreStore.instance;
    final items = store.visible;

    // Status (memuat / error / kosong) tampil di bawah kolom pencarian.
    Widget? status;
    if (store.isSearching) {
      if (store.searchBusy) {
        status = const ExploreLoading();
      } else if (store.searchError != null) {
        status = ExploreLoadError(
          message: store.searchError!,
          onRetry: store.retrySearch,
        );
      } else if (items.isEmpty) {
        status = _EmptyText(
          store.category == null
              ? 'Tidak ada tempat wisata untuk "${store.query}". '
                  'Coba kata lain, mis. nama pantai, gunung, atau kota.'
              : 'Tidak ada hasil kategori ${store.category} untuk '
                  '"${store.query}".',
        );
      }
    } else if (!store.isLoaded && store.error != null) {
      status = ExploreLoadError(
        message: store.error!,
        onRetry: () => store.load(force: true),
      );
    } else if (!store.isLoaded) {
      status = const ExploreLoading();
    } else if (items.isEmpty) {
      status = const _EmptyText('Belum ada destinasi di kategori ini.');
    }

    return LazyLoadScrollView(
      // Agar tarik-untuk-memuat-ulang (RefreshIndicator) tetap berfungsi.
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: status == null ? items.length : 0,
      // Kelipatan jumlah kolom supaya baris grid selalu penuh.
      pageSize: columns * 3,
      builder: (context, visible) => [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            verticalPadding,
            sidePadding,
            isMd ? 32 : 16,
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
                SizedBox(height: isMd ? 28 : 16),
                TextField(
                  controller: _search,
                  onChanged: store.setQuery,
                  textInputAction: TextInputAction.search,
                  onSubmitted: store.setQuery,
                  decoration: InputDecoration(
                    hintText: 'Cari pantai, gunung, candi, kota...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: store.query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close),
                            onPressed: _clearSearch,
                          ),
                    filled: true,
                    fillColor: AppColors.muted,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in [null, ...exploreCategories])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c ?? 'Semua'),
                            selected: store.category == c,
                            onSelected: (_) => store.setCategory(c),
                            showCheckmark: false,
                          ),
                        ),
                    ],
                  ),
                ),
                if (store.isSearching && status == null) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${items.length} tempat untuk "${store.query}"',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
                if (status != null) ...[const SizedBox(height: 24), status],
              ],
            ),
          ),
        ),
        // Kartu (dan gambarnya) baru dibuat saat mendekati layar.
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          sliver: SliverGrid.builder(
            gridDelegate: ExploreGrid.delegate(
              context,
              screenWidth - sidePadding * 2,
            ),
            itemCount: visible,
            itemBuilder: (context, i) => ExploreCard(
              key: ValueKey(items[i].pageId),
              destination: items[i],
            ),
          ),
        ),
      ],
      trailingSlivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(sidePadding, 24, sidePadding, 0),
            child: const Text(
              'Data destinasi dari Wikipedia bahasa Indonesia (CC BY-SA).',
              style: TextStyle(fontSize: 12, color: AppColors.mutedForeground),
            ),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: verticalPadding)),
        const SliverToBoxAdapter(child: SiteFooter()),
      ],
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.mutedForeground, height: 1.5),
      ),
    );
  }
}
