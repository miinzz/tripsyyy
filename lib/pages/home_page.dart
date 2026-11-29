import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/bottom_menu_bar.dart';
import '../widgets/destinations_section.dart';
import '../widgets/features_section.dart';
import '../widgets/footer.dart';
import '../widgets/hero_section.dart';
import '../widgets/navbar.dart';

/// Halaman beranda: navbar tetap (fixed) di atas, konten bisa di-scroll.
///
/// Navbar mengikuti latar di belakangnya:
/// - paling atas hero: tanpa latar, teks putih;
/// - di-scroll tapi masih di atas hero (gelap): kaca gelap, teks putih;
/// - sudah melewati hero (latar terang): kaca putih, teks gelap.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _navbarHeight = 64.0;

  final _heroKey = GlobalKey();
  bool _scrolled = false;
  bool _overHero = true;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    final offset = n.metrics.pixels;
    final heroHeight = _heroKey.currentContext?.size?.height ?? 0;

    final scrolled = offset > 8;
    // Navbar masih di atas hero selama bagian bawah navbar belum melewati hero.
    final overHero = offset + _navbarHeight < heroHeight;

    if (scrolled != _scrolled || overHero != _overHero) {
      setState(() {
        _scrolled = scrolled;
        _overHero = overHero;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const BottomMenuBar(current: '/'),
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  HeroSection(key: _heroKey),
                  const DestinationsSection(),
                  const FeaturesSection(),
                  const SiteFooter(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SiteNavbar(dark: _overHero, glass: _scrolled),
          ),
        ],
      ),
    );
  }
}
