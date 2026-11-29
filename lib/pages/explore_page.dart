import 'package:flutter/material.dart';

import '../data/explore_store.dart';
import '../theme.dart';
import '../widgets/app_container.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/explore_card.dart';
import '../widgets/explore_state_views.dart';
import '../widgets/footer.dart';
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
              child: const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: Column(children: [_ExploreSection(), SiteFooter()]),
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

    return Container(
      width: double.infinity,
      color: AppColors.background,
      padding: EdgeInsets.symmetric(vertical: isMd ? 96 : 48),
      child: AppContainer(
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
            const SizedBox(height: 48),
            ListenableBuilder(
              listenable: ExploreStore.instance,
              builder: (context, _) {
                final store = ExploreStore.instance;

                if (!store.isLoaded && store.error != null) {
                  return ExploreLoadError(
                    message: store.error!,
                    onRetry: () => store.load(force: true),
                  );
                }
                if (!store.isLoaded) return const ExploreLoading();

                final items = store.items;
                if (items.isEmpty) {
                  return const Text(
                    'Belum ada destinasi.',
                    style: TextStyle(color: AppColors.mutedForeground),
                  );
                }

                return GridView.count(
                  crossAxisCount: columns,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 3 / 4,
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final d in items)
                      ExploreCard(key: ValueKey(d.slug), destination: d),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}