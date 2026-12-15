import 'package:flutter/material.dart';

import '../data/itinerary_store.dart';
import '../theme.dart';
import 'bottom_menu_bar.dart';
import 'navbar.dart';

const cardDecoration = BoxDecoration(
  color: AppColors.card,
  borderRadius: BorderRadius.all(Radius.circular(16)),
  border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
);

class ItineraryShell extends StatelessWidget {
  const ItineraryShell({
    super.key,
    required this.child,
    this.floatingActionButton,
  });

  final Widget child;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: const BottomMenuBar(current: '/itinerary'),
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
              child: SiteNavbar(activeRoute: '/itinerary'),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StoreGate extends StatefulWidget {
  const StoreGate({super.key, required this.builder});

  final Widget Function(BuildContext context, ItineraryStore store) builder;

  @override
  State<StoreGate> createState() => _StoreGateState();
}

class _StoreGateState extends State<StoreGate> {
  final ItineraryStore _store = ItineraryStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        if (!_store.isLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        final error = _store.loadError;
        if (error != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(error, textAlign: TextAlign.center),
                TextButton(
                  onPressed: _store.reload,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          );
        }
        return widget.builder(context, _store);
      },
    );
  }
}

/// Item menu titik tiga dengan ikon. [destructive] = merah (mis. Hapus).
PopupMenuItem<T> menuAction<T>({
  required T value,
  required IconData icon,
  required String label,
  bool destructive = false,
}) {
  final color = destructive ? AppColors.destructive : AppColors.foreground;
  return PopupMenuItem<T>(
    value: value,
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: destructive ? AppColors.destructive : AppColors.primary,
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class MetaItem extends StatelessWidget {
  const MetaItem({
    super.key,
    required this.icon,
    required this.text,
    this.color = AppColors.mutedForeground,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, height: 1.43, color: color),
          ),
        ),
      ],
    );
  }
}

class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // Tombol kembali berupa ikon saja; [label] dipakai sebagai tooltip.
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: const Icon(Icons.arrow_back, size: 24),
      color: AppColors.foreground,
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: const EdgeInsets.all(8),
      ),
    );
  }
}

/// Judul halaman dengan tombol kembali di sampingnya: "←  Judul".
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.backLabel,
    required this.onBack,
    this.subtitle,
    this.below,
    this.trailing,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;
  final String? subtitle;

  /// Konten tambahan di bawah judul, rata kiri dengan teks judul.
  final Widget? below;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isMd = Responsive.isMd(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.translate(
          offset: const Offset(-8, 0),
          child: BackLink(label: backLabel, onPressed: onBack),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: serif(
                    size: isMd ? 28 : 22,
                    weight: FontWeight.w800,
                    color: AppColors.navy,
                    height: 1.3,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
                if (below != null) ...[
                  const SizedBox(height: 6),
                  below!,
                ],
              ],
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class NotFoundView extends StatelessWidget {
  const NotFoundView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off,
              size: 48,
              color: AppColors.mutedForeground,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil('/itinerary', (r) => r.isFirst),
              child: const Text('Kembali ke Itinerary Saya'),
            ),
          ],
        ),
      ),
    );
  }
}
