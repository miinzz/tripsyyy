import 'package:flutter/material.dart';

/// Lebar decode gambar (piksel fisik) sesuai ukuran tempatnya di layar.
/// Mengurangi memori & beban decode sehingga scroll tetap mulus.
int? decodeWidth(BuildContext context, BoxConstraints constraints) {
  final w = constraints.maxWidth;
  if (!w.isFinite || w <= 0) return null;
  final dpr = MediaQuery.devicePixelRatioOf(context);
  return (w * dpr).round();
}

/// Efek muncul perlahan saat gambar selesai dimuat.
Widget fadeInFrame(
  BuildContext context,
  Widget child,
  int? frame,
  bool wasSynchronouslyLoaded,
) {
  if (wasSynchronouslyLoaded) return child;
  return AnimatedOpacity(
    opacity: frame == null ? 0 : 1,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
    child: child,
  );
}

class AssetPhoto extends StatelessWidget {
  const AssetPhoto(this.path, {super.key, this.semanticLabel});

  final String path;
  final String? semanticLabel;

  static const _placeholder = ColoredBox(
    color: Color(0xFF334155),
    child: Center(
      child: Icon(Icons.image_outlined, color: Color(0x4DFFFFFF), size: 48),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isNetwork = path.startsWith('http://') || path.startsWith('https://');

    return LayoutBuilder(
      builder: (context, constraints) {
        final cacheWidth = decodeWidth(context, constraints);
        if (isNetwork) {
          return Image.network(
            path,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: cacheWidth,
            semanticLabel: semanticLabel,
            frameBuilder: fadeInFrame,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : _placeholder,
            errorBuilder: (context, error, stackTrace) => _placeholder,
          );
        }
        return Image.asset(
          path,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: cacheWidth,
          semanticLabel: semanticLabel,
          frameBuilder: fadeInFrame,
          errorBuilder: (context, error, stackTrace) => _placeholder,
        );
      },
    );
  }
}
