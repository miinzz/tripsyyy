import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/bookmark_store.dart';
import '../data/explore_destinations.dart';
import '../data/explore_store.dart';
import '../models/explore_destination.dart';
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
              onRefresh: () => Future.wait([
                ExploreStore.instance.load(force: true),
                if (BookmarkStore.instance.isLoggedIn)
                  BookmarkStore.instance.reload(),
              ]),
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

  /// Mode "Tersimpan": hanya menampilkan destinasi yang di-bookmark user.
  /// Kolom pencarian pada mode ini menyaring daftar tersimpan secara lokal
  /// (tanpa memanggil pencarian Wikipedia).
  bool _savedOnly = false;

  void _toggleSaved(bool value) {
    if (value == _savedOnly) return;
    // Kosongkan pencarian agar tidak tertinggal saat berpindah mode.
    _search.clear();
    ExploreStore.instance.setQuery('');
    FocusScope.of(context).unfocus();
    setState(() => _savedOnly = value);
    if (value) BookmarkStore.instance.ensureLoaded();
  }

  void _onSearchChanged(String value) {
    if (_savedOnly) {
      setState(() {}); // saring daftar tersimpan secara lokal
    } else {
      ExploreStore.instance.setQuery(value);
    }
  }

  List<ExploreDestination> _savedItems(ExploreStore store) {
    final q = _search.text.trim().toLowerCase();
    final cat = store.category;
    return [
      for (final d in BookmarkStore.instance.items)
        if ((cat == null || d.category == cat) &&
            (q.isEmpty || d.title.toLowerCase().contains(q)))
          d,
    ];
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    ExploreStore.instance.setQuery('');
    FocusScope.of(context).unfocus();
    if (_savedOnly) setState(() {});
  }

  // Didengarkan DI SINI (bukan di luar dengan `const _ExploreSection()`):
  // widget const tidak pernah di-rebuild, sehingga status memuat
  // pencarian tidak pernah hilang meski hasilnya sudah datang.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([
          ExploreStore.instance,
          BookmarkStore.instance,
        ]),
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
    final bookmarks = BookmarkStore.instance;
    final items = _savedOnly ? _savedItems(store) : store.visible;
    final searchText = _search.text;

    // Status (memuat / error / kosong) tampil di bawah kolom pencarian.
    Widget? status;
    if (_savedOnly) {
      if (!bookmarks.isLoggedIn) {
        status = _SavedLoginPrompt(
          onLogin: () => Navigator.of(context)
              .pushNamed('/auth', arguments: {'redirect': '/explore'}),
        );
      } else if (!bookmarks.isLoaded) {
        status = const ExploreLoading();
      } else if (bookmarks.error != null && bookmarks.count == 0) {
        status = ExploreLoadError(
          message: bookmarks.error!,
          onRetry: bookmarks.reload,
        );
      } else if (items.isEmpty) {
        status = _EmptyText(
          bookmarks.count == 0
              ? 'Belum ada destinasi tersimpan. Ketuk ikon bookmark pada '
                  'kartu destinasi untuk menyimpannya.'
              : 'Tidak ada destinasi tersimpan yang cocok dengan filter '
                  'saat ini.',
        );
      }
    } else if (store.isSearching) {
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Temukan Destinasi',
                  textAlign: TextAlign.center,
                  style: serif(
                    size: isMd ? 48 : 30,
                    weight: FontWeight.w800,
                    height: isMd ? 1.0 : 1.2,
                  ),
                ),
                SizedBox(height: isMd ? 28 : 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: _onSearchChanged,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: _savedOnly
                              ? 'Cari di destinasi tersimpan...'
                              : 'Cari pantai, gunung, candi, kota...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchText.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(Icons.close),
                                  onPressed: _clearSearch,
                                ),
                          filled: true,
                          fillColor: AppColors.muted,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _SavedToggleButton(
                      active: _savedOnly,
                      count: bookmarks.isLoggedIn ? bookmarks.count : 0,
                      onTap: () => _toggleSaved(!_savedOnly),
                    ),
                  ],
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
                if (!_savedOnly && store.isSearching && status == null) ...[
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
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.mutedForeground, height: 1.5),
        ),
      ),
    );
  }
}

class _SavedLoginPrompt extends StatelessWidget {
  const _SavedLoginPrompt({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Masuk untuk melihat destinasi yang kamu simpan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedForeground, height: 1.5),
          ),
          const SizedBox(height: 12),
          Center(
            child: FilledButton(onPressed: onLogin, child: const Text('Masuk')),
          ),
        ],
      ),
    );
  }
}

/// Tombol bookmark di samping kolom pencarian: menampilkan hanya
/// destinasi yang tersimpan.
class _SavedToggleButton extends StatelessWidget {
  const _SavedToggleButton({
    required this.active,
    required this.count,
    required this.onTap,
  });

  final bool active;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: AppColors.primary,
      child: IconButton(
        tooltip: active ? 'Tampilkan semua destinasi' : 'Lihat tersimpan',
        isSelected: active,
        onPressed: onTap,
        icon: const Icon(Icons.bookmark_border, size: 22),
        selectedIcon: const Icon(Icons.bookmark, size: 22),
        style: IconButton.styleFrom(
          fixedSize: const Size(48, 48),
          backgroundColor: active ? AppColors.skyLight : AppColors.muted,
          foregroundColor: active ? AppColors.navy : AppColors.foreground,
        ),
      ),
    );
  }
}
