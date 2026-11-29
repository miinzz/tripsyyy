import 'package:flutter/material.dart';

import '../data/explore_destinations.dart';
import '../theme.dart';
import '../widgets/app_container.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/explore_card.dart';
import '../widgets/footer.dart';
import '../widgets/navbar.dart';

/// Rute `/explore` - galeri kartu destinasi. Isi kartu diatur langsung di
/// `lib/data/explore_destinations.dart`.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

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
          const Expanded(
            child: SingleChildScrollView(
              child: Column(children: [_ExploreSection(), SiteFooter()]),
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

    // Untuk backend: ganti baris ini dengan data dari API
    // (mis. pakai FutureBuilder lalu ubah JSON menjadi ExploreDestination).
    const items = exploreDestinations;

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
            if (items.isEmpty)
              const Text(
                'Belum ada destinasi.',
                style: TextStyle(color: AppColors.mutedForeground),
              )
            else
              GridView.count(
                crossAxisCount: columns,
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                childAspectRatio: 3 / 4,
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final d in items) ExploreCard(destination: d),
                ],
              ),
          ],
        ),
      ),
    );
  }
}