import 'package:flutter/material.dart';

import '../data/bookmark_store.dart';
import '../models/explore_destination.dart';
import '../theme.dart';

enum BookmarkButtonStyle {
  /// Lingkaran putih kecil di atas foto kartu.
  overlay,

  /// Tombol outline berlabel, untuk halaman detail.
  outlined,
}

/// Tombol simpan/hapus destinasi dari daftar Tersimpan.
class BookmarkButton extends StatefulWidget {
  const BookmarkButton({
    super.key,
    required this.destination,
    this.style = BookmarkButtonStyle.overlay,
    this.loginRedirect = '/explore',
  });

  final ExploreDestination destination;
  final BookmarkButtonStyle style;

  /// Rute tujuan setelah user selesai masuk (login).
  final String loginRedirect;

  @override
  State<BookmarkButton> createState() => _BookmarkButtonState();
}

class _BookmarkButtonState extends State<BookmarkButton> {
  @override
  void initState() {
    super.initState();
    BookmarkStore.instance.ensureLoaded();
  }

  Future<void> _onTap() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final redirect = widget.loginRedirect;

    final result = await BookmarkStore.instance.toggle(widget.destination);
    switch (result) {
      case BookmarkResult.needLogin:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: const Text('Masuk dulu untuk menyimpan destinasi.'),
            action: SnackBarAction(
              label: 'Masuk',
              onPressed: () => navigator
                  .pushNamed('/auth', arguments: {'redirect': redirect}),
            ),
          ));
      case BookmarkResult.added:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('"${widget.destination.title}" disimpan.'),
            duration: const Duration(seconds: 2),
          ));
      case BookmarkResult.removed:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('"${widget.destination.title}" dihapus dari Tersimpan.'),
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: 'Urungkan',
              onPressed: () =>
                  BookmarkStore.instance.toggle(widget.destination),
            ),
          ));
      case BookmarkResult.busy:
      case BookmarkResult.failed:
        break; // pesan error (bila ada) sudah ditampilkan oleh store
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = BookmarkStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final id = widget.destination.pageId;
        final saved = store.isBookmarked(id);
        final busy = store.isBusy(id);
        final tip = saved ? 'Hapus dari Tersimpan' : 'Simpan destinasi';

        if (widget.style == BookmarkButtonStyle.outlined) {
          return OutlinedButton.icon(
            onPressed: busy ? null : _onTap,
            icon: Icon(
              saved ? Icons.bookmark : Icons.bookmark_border,
              size: 18,
            ),
            label: Text(saved ? 'Tersimpan' : 'Simpan'),
            style: OutlinedButton.styleFrom(
              foregroundColor: saved ? AppColors.primary : null,
              side: saved ? const BorderSide(color: AppColors.primary) : null,
            ),
          );
        }

        return Semantics(
          button: true,
          toggled: saved,
          label: tip,
          child: Tooltip(
            message: tip,
            child: Material(
              color: const Color(0xE6FFFFFF),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: busy ? null : _onTap,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    saved ? Icons.bookmark : Icons.bookmark_border,
                    size: 20,
                    color: saved ? AppColors.primary : AppColors.foreground,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
