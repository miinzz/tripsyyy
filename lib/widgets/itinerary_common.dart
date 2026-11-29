import 'package:flutter/material.dart';

import '../data/itinerary_store.dart';
import '../theme.dart';
import 'bottom_menu_bar.dart';
import 'navbar.dart';

/// Dekorasi kartu putih berborder, dipakai di semua halaman itinerary.
const cardDecoration = BoxDecoration(
  color: AppColors.card,
  borderRadius: BorderRadius.all(Radius.circular(16)),
  border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
);

/// Kerangka halaman itinerary: navbar yang sudah ada di atas (menu Itinerary
/// aktif), isi dibatasi lebar 800 dan rata tengah.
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

/// Memastikan data sudah dimuat. Selama memuat tampil indikator loading.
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

/// Ikon kecil + teks (tanggal, jumlah peserta, cuaca, dst.).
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

/// Tautan "← Label" di bagian atas halaman.
class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.arrow_back, size: 18),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        alignment: Alignment.centerLeft,
      ),
    );
  }
}

/// Tampilan saat itinerary / hari tidak ditemukan.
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
